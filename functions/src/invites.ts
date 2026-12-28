/**
 * Phase 8: invite a friend (SPEC 22-H, decision D5). A code gives nothing:
 * no money, no discount, no reward. It only counts who joined. The inviter
 * never learns who it was.
 */
import { randomInt } from "node:crypto";

import { DocumentSnapshot, FieldValue, Transaction } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { requireUid } from "./auth_guard";
import { db } from "./firebase";
import { notify } from "./notify";
import { enforceRateLimit } from "./rate_limit";

/** No 0/O, 1/I/L: easy to read out and to type. */
const ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";

const codeRef = (code: string): FirebaseFirestore.DocumentReference => db().collection("invite_codes").doc(code);

const newCode = (): string => Array.from({ length: 8 }, () => ALPHABET[randomInt(ALPHABET.length)]).join("");

async function invitesEnabled(): Promise<boolean> {
  return (await db().collection("app_settings").doc("public").get()).get("referralEnabled") !== false;
}

/** getInviteCode: the caller's code (made once) and how many joined. */
export async function getInviteCodeHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ code: string; joined: number }> {
  const uid = requireUid(request);
  if (request.data !== undefined && request.data !== null) {
    if (typeof request.data !== "object" || Object.keys(request.data).length > 0) {
      throw new HttpsError("invalid-argument", "invalid-input");
    }
  }
  await enforceRateLimit(uid, "getInviteCode", now);
  if (!(await invitesEnabled())) throw new HttpsError("failed-precondition", "invites-off");
  const code = await db().runTransaction(async (tx) => {
    const [profile, mine] = await Promise.all([
      tx.get(db().collection("users").doc(uid)),
      tx.get(db().collection("invite_codes").where("uid", "==", uid).limit(1)),
    ]);
    if (!profile.exists) throw new HttpsError("failed-precondition", "profile-required");
    if (profile.get("isSuspended") === true) throw new HttpsError("permission-denied", "account-suspended");
    if (!mine.empty) return mine.docs[0].id;
    const made = newCode();
    tx.create(codeRef(made), { uid, createdAt: FieldValue.serverTimestamp() });
    return made;
  });
  const joined = await db().collection("referrals").where("inviterUid", "==", uid).count().get();
  return { code, joined: joined.data().count };
}

/** Read part for createProfile. Null: no code, wrong code or switched off. */
export async function readInvite(tx: Transaction, uid: string, code: string | null): Promise<string | null> {
  if (!code) return null;
  const [invite, settings] = await Promise.all([
    tx.get(codeRef(code)),
    tx.get(db().collection("app_settings").doc("public")),
  ]);
  const inviter: unknown = invite.get("uid");
  if (typeof inviter !== "string" || inviter === uid || settings.get("referralEnabled") === false) return null;
  const profile: DocumentSnapshot = await tx.get(db().collection("users").doc(inviter));
  return profile.exists && profile.get("isSuspended") !== true ? inviter : null;
}

/** Write part for createProfile. */
export function writeReferral(tx: Transaction, uid: string, inviterUid: string): void {
  tx.set(db().collection("referrals").doc(uid), { inviterUid, createdAt: FieldValue.serverTimestamp() });
  // A random id and no params: the entry never says who joined. A changed app
  // could still compare its time with new profiles (accepted, BLM-R-0031).
  notify(tx, { id: db().collection("notifications").doc().id, uid: inviterUid, type: "friend_joined", params: {} });
}

/** Account deletion: the code, and referrals in both directions. */
export async function deleteInviteData(uid: string): Promise<void> {
  const codes = await db().collection("invite_codes").where("uid", "==", uid).get();
  await Promise.all(codes.docs.map((d) => d.ref.delete()));
  await db().collection("referrals").doc(uid).delete();
  for (let pass = 0; pass < 100; pass++) {
    const mine = await db().collection("referrals").where("inviterUid", "==", uid).limit(300).get();
    if (mine.empty) return;
    const batch = db().batch();
    mine.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
  }
}
