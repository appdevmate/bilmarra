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
import type { UserRecord } from "firebase-admin/auth";
import { DocumentData, FieldValue, Timestamp, Transaction } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { isSuspendedStatus, statusRef } from "./account_status";
import { adminInput, adminLog, invalid, requireAdmin, requireNote } from "./admin_guard";
import { REJOIN_BLOCK_DAYS } from "./config";
import { adminAuth, db } from "./firebase";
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

/** Adds the blocks of a suspended person, in the transaction. Older ones stay. */
export function writeRejoinBlocks(tx: Transaction, user: Identity, reason: string | null): void {
  for (const id of identifiers(user)) {
    tx.set(blocks().doc(id), { uid: user.uid, reason, until: null, createdAt: FieldValue.serverTimestamp() });
  }
}

/** Lifting a suspension takes the blocks away (a query, so read first). */
export const rejoinBlocksOf = (tx: Transaction, uid: string): Promise<FirebaseFirestore.QuerySnapshot> =>
  tx.get(blocks().where("uid", "==", uid));

/** Account deletion of a suspended person: the phone or email of today too. */
export async function blockIdentifiers(uid: string): Promise<void> {
  const user = await adminAuth()
    .getUser(uid)
    .catch(() => null);
  if (!user) return;
  await db().runTransaction(async (tx) => {
    const status = await tx.get(statusRef(uid));
    if (isSuspendedStatus(status)) writeRejoinBlocks(tx, user, (status.get("reason") as string | null) ?? null);
  });
}

/** The account is gone: the 12 months start, and the uid goes. */
export async function startRejoinBlock(uid: string, now: Date = new Date()): Promise<void> {
  const mine = await blocks().where("uid", "==", uid).get();
  const batch = db().batch();
  const until = Timestamp.fromMillis(now.getTime() + REJOIN_BLOCK_DAYS * DAY_MS);
  for (const doc of mine.docs) batch.update(doc.ref, { uid: null, until });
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
 * removeRejoinBlock (admin): {contact, note}. The contact is hashed and
 * never stored or logged; the answer says only if a block was there.
 */
export async function removeRejoinBlockHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ removed: boolean }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["contact", "note"]);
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
  return db().runTransaction(async (tx) => {
    const block = await tx.get(blocks().doc(id));
    if (!block.exists) return { removed: false };
    // While the account exists the suspension itself must be lifted.
    if (block.get("uid") !== null) throw new HttpsError("failed-precondition", "account-exists");
    tx.delete(block.ref);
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
