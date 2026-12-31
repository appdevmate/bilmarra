/**
 * Suspended people who come back with a new account (Phase 10, decision D3,
 * BLM-D-0021). At a suspension, a keyed hash of the confirmed phone, the
 * verified email and the Google or Apple id goes to rejoin_blocks/{hash}
 * (server only). After the account is deleted it lasts 12 months. Someone
 * else with the same phone or email cannot make a profile, publish a trip
 * or send a request meanwhile.
 *
 * Only hashes are stored, with the reason group. The uid is there only while
 * the account exists. An admin can take a block away, because a phone
 * number can get a new owner.
 */
import { randomUUID } from "node:crypto";

import type { UserRecord } from "firebase-admin/auth";
import { DocumentData, FieldValue, Timestamp, Transaction } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { isSuspendedStatus, statusRef } from "./account_status";
import { adminInput, adminLog, invalid, requireAdmin, requireNote } from "./admin_guard";
import { REJOIN_BLOCK_DAYS } from "./config";
import { adminAuth, authUser, db } from "./firebase";
import { enforceRateLimit } from "./rate_limit";
import { keyedHash } from "./secrets";
import { toWesternDigits } from "./validation";

const DAY_MS = 24 * 3600_000;
/** Part of every id. A new secret gets a new version. */
const VERSION = "v1";

type Identity = Pick<UserRecord, "uid" | "phoneNumber" | "email" | "emailVerified" | "providerData">;
type Kind = "phone" | "email" | "google.com" | "apple.com";

const blocks = (): FirebaseFirestore.CollectionReference => db().collection("rejoin_blocks");
const hashOf = (kind: Kind, value: string): string =>
  `${VERSION}_${keyedHash("id", `rejoin:${kind}:${value.trim().toLowerCase()}`)}`;

/** Confirmed identifiers only: an unverified email can belong to anyone. */
function identifiers(user: Identity): string[] {
  const ids: string[] = [];
  if (user.phoneNumber) ids.push(hashOf("phone", user.phoneNumber));
  if (user.email && user.emailVerified) ids.push(hashOf("email", user.email));
  for (const p of user.providerData ?? []) {
    if (p.providerId === "google.com" || p.providerId === "apple.com") ids.push(hashOf(p.providerId, p.uid));
  }
  return ids;
}

/**
 * Adds the blocks of a suspended person. Reads first and gives back the
 * write, because a transaction reads before it writes.
 *
 * A block that a deleted account left behind is taken over, so its 12 months
 * start again when this account goes too. `prior` keeps what was there:
 * lifting this suspension puts it back. The block of another account that
 * still exists stays theirs.
 */
export async function prepareRejoinBlocks(tx: Transaction, user: Identity, reason: string | null): Promise<() => void> {
  const refs = identifiers(user).map((id) => blocks().doc(id));
  if (refs.length === 0) return () => undefined;
  const old = await tx.getAll(...refs);
  return () => {
    for (const doc of old) {
      const owner = doc.exists ? (doc.get("uid") as string | null) : user.uid;
      if (owner !== null && owner !== user.uid) continue;
      const until = (doc.get("until") as Timestamp | null | undefined) ?? null;
      const prior =
        owner === null && until !== null && until.toMillis() > Date.now()
          ? { until, group: (doc.get("group") as string | null) ?? null, reason: (doc.get("reason") as string | null) ?? null }
          : ((doc.get("prior") as DocumentData | null | undefined) ?? null);
      tx.set(doc.ref, { uid: user.uid, reason, until: null, group: null, prior, createdAt: FieldValue.serverTimestamp() });
    }
  };
}

/** The suspension is lifted: the block goes, or what it had taken over is back. */
export function liftRejoinBlock(tx: Transaction, block: FirebaseFirestore.QueryDocumentSnapshot): void {
  const prior = (block.get("prior") as DocumentData | null | undefined) ?? null;
  if (prior === null) tx.delete(block.ref);
  else tx.update(block.ref, { uid: null, prior: null, ...prior });
}

/** Lifting a suspension takes the blocks away (a query, so read first). */
export const rejoinBlocksOf = (tx: Transaction, uid: string): Promise<FirebaseFirestore.QuerySnapshot> =>
  tx.get(blocks().where("uid", "==", uid));

/** Account deletion of a suspended person: the phone or email of today too. */
export async function blockIdentifiers(uid: string): Promise<void> {
  const user = await authUser(uid);
  if (!user) return;
  await db().runTransaction(async (tx) => {
    const status = await tx.get(statusRef(uid));
    if (!isSuspendedStatus(status)) return;
    (await prepareRejoinBlocks(tx, user, (status.get("reason") as string | null) ?? null))();
  });
}

/**
 * The account is gone: the 12 months start, and the uid goes. A random group
 * id keeps the blocks of one person together, so an admin can take back a
 * mistake as a whole.
 */
export async function startRejoinBlock(uid: string, now: Date = new Date()): Promise<void> {
  const mine = await blocks().where("uid", "==", uid).get();
  const batch = db().batch();
  const until = Timestamp.fromMillis(now.getTime() + REJOIN_BLOCK_DAYS * DAY_MS);
  const group = randomUUID();
  for (const doc of mine.docs) batch.update(doc.ref, { uid: null, until, group, prior: null });
  await batch.commit();
}

/** Throws when this phone, email or account belongs to someone who is blocked. */
export async function refuseRejoin(user: Identity, now: Date = new Date()): Promise<void> {
  const ids = identifiers(user);
  if (ids.length === 0) return;
  const found = await db().getAll(...ids.map((id) => blocks().doc(id)));
  const blocked = found.some((d) => {
    if (!d.exists || d.get("uid") === user.uid) return false;
    const until = d.get("until") as Timestamp | null;
    return until === null || until.toMillis() > now.getTime();
  });
  if (blocked) throw new HttpsError("permission-denied", "account-blocked");
}

/**
 * Daily: removes blocks that ended, and starts the 12 months of an account
 * whose sign-in was removed without deleteMyAccount.
 */
export async function runRejoinCleanup(now: Date = new Date()): Promise<{ removed: number; started: number }> {
  const result = { removed: 0, started: 0 };
  for (;;) {
    const old = await blocks().where("until", "<=", Timestamp.fromDate(now)).limit(200).get();
    if (old.empty) break;
    const batch = db().batch();
    old.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
    result.removed += old.size;
  }
  const waiting: DocumentData[] = (await blocks().where("until", "==", null).select("uid").get()).docs.map((d) => d.data());
  const uids = [...new Set(waiting.map((d) => d.uid as unknown).filter((u): u is string => typeof u === "string"))];
  for (let i = 0; i < uids.length; i += 100) {
    const answer = await adminAuth().getUsers(uids.slice(i, i + 100).map((uid) => ({ uid })));
    for (const gone of answer.notFound) {
      await startRejoinBlock((gone as { uid: string }).uid, now);
      result.started++;
    }
  }
  return result;
}

/**
 * removeRejoinBlock (admin): {contact, all, note}. The contact is hashed and
 * never stored or logged. `all: false` is for a number or email with a new
 * owner; `all: true` takes back every block of the same person, also Google
 * and Apple, which nobody can type.
 *
 * While the suspended account still uses the contact, the suspension itself
 * must be lifted. A contact it no longer has, or an account that is half
 * deleted, can be freed here.
 */
export async function removeRejoinBlockHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ removed: true }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["contact", "all", "note"]);
  if (typeof data.all !== "boolean") throw invalid("all");
  const all = data.all;
  if (typeof data.contact !== "string") throw invalid("contact");
  const contact = toWesternDigits(data.contact.trim());
  const phone = contact.replace(/[\s()-]/g, "");
  const id = /^[^\s@]{1,64}@[^\s@]{1,190}$/.test(contact)
    ? hashOf("email", contact)
    : /^\+\d{8,15}$/.test(phone)
      ? hashOf("phone", phone)
      : /^\d{8}$/.test(phone)
        ? hashOf("phone", `+974${phone}`)
        : null;
  if (id === null) throw invalid("contact");
  const note = requireNote(data.note);
  await enforceRateLimit(adminUid, "adminWrite", now);
  const owner = ((await blocks().doc(id).get()).get("uid") as string | null | undefined) ?? null;
  const account = owner === null ? null : await authUser(owner);
  const stillUsed = account !== null && identifiers(account).includes(id);
  return db().runTransaction(async (tx) => {
    const block = await tx.get(blocks().doc(id));
    if (!block.exists) throw new HttpsError("not-found", "block-not-found");
    const uid = block.get("uid") as string | null;
    // Changed since the look above: the admin tries again.
    if (uid !== owner && uid !== null) throw new HttpsError("aborted", "block-changed");
    const profile = uid === null ? null : await tx.get(db().collection("users").doc(uid));
    if (uid !== null && stillUsed && profile?.exists) throw new HttpsError("failed-precondition", "account-exists");
    const group = block.get("group") as string | null | undefined;
    const family = all && uid === null && group ? await tx.get(blocks().where("group", "==", group)) : null;
    // Blocks of the same person that a second suspended account took over.
    const taken = all && uid === null && group ? await tx.get(blocks().where("prior.group", "==", group)) : null;
    tx.delete(block.ref);
    taken?.docs.forEach((d) => tx.update(d.ref, { prior: null }));
    family?.docs.filter((d) => d.id !== id).forEach((d) => tx.delete(d.ref));
    adminLog(tx, {
      adminUid,
      action: "remove_rejoin_block",
      target: "rejoin_blocks",
      before: "blocked",
      after: "removed",
      reason: (block.get("reason") as string | null) ?? null,
      note,
    });
    return { removed: true };
  });
}
