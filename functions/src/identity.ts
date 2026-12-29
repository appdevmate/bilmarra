/**
 * Identity check, Level 2 (SPEC 6). MOCK ONLY: no real provider is chosen
 * (owner decision). It works on the emulators and is refused everywhere
 * else, for the person and for the admin. No document or photo is asked for.
 */
import { randomUUID } from "node:crypto";

import { FieldValue } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { readPerson, requireActive } from "./account_status";
import { adminInput, adminLog, invalid, optionalNote, refuseOwn, requireAdmin, requireId, requireOneOf } from "./admin_guard";
import { requireUid } from "./auth_guard";
import { IDENTITY_REJECT_REASONS, isEmulator } from "./config";
import { adminAuth, db } from "./firebase";
import { notify } from "./notify";
import { level1From } from "./profile";
import { enforceRateLimit } from "./rate_limit";

export interface IdentityProvider {
  readonly name: string;
  /** Starts a check and returns the provider's reference. */
  start(): Promise<string>;
}

/** TEST VERSION: checks nothing. The admin decides on the dashboard. */
export class MockIdentityProvider implements IdentityProvider {
  readonly name = "mock";
  start(): Promise<string> {
    return Promise.resolve(`mock-${randomUUID()}`);
  }
}

function provider(): IdentityProvider {
  if (!isEmulator()) throw new HttpsError("failed-precondition", "identity-unavailable");
  return new MockIdentityProvider();
}

export const verificationRef = (uid: string): FirebaseFirestore.DocumentReference =>
  db().collection("traveler_verifications").doc(uid);
const reviewRef = (uid: string): FirebaseFirestore.DocumentReference =>
  verificationRef(uid).collection("private").doc("review");

/** requestIdentityCheck: a person with Level 1 asks for Level 2. */
export async function requestIdentityCheckHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: "pending" }> {
  const uid = requireUid(request);
  adminInput(request.data ?? {}, []);
  const chosen = provider();
  await enforceRateLimit(uid, "requestIdentityCheck", now);
  const reference = await chosen.start();
  await db().runTransaction(async (tx) => {
    const [person, old] = await Promise.all([readPerson(tx, uid), tx.get(verificationRef(uid))]);
    const level = Number(requireActive(person).verificationLevel ?? 0);
    if (level < 1) throw new HttpsError("failed-precondition", "level1-first");
    if (level >= 2) throw new HttpsError("already-exists", "already-verified");
    if (old.get("status") === "pending") return;
    tx.set(verificationRef(uid), {
      uid,
      status: "pending",
      reason: null,
      createdAt: FieldValue.serverTimestamp(),
      decidedAt: null,
    });
    tx.set(reviewRef(uid), { provider: chosen.name, providerRef: reference });
  });
  return { status: "pending" };
}

/** decideIdentityCheck: approve or reject a waiting check, or take Level 2 back. */
export async function decideIdentityCheckHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: string; verificationLevel: number }> {
  const adminUid = await requireAdmin(request);
  provider();
  const data = adminInput(request.data, ["uid", "decision", "reason", "note"]);
  const uid = requireId(data.uid, "uid");
  const decision = requireOneOf(data.decision, ["approve", "reject", "revoke"] as const, "decision");
  if (decision === "approve" && data.reason !== undefined && data.reason !== null) throw invalid("reason");
  const reason = decision === "approve" ? null : requireOneOf(data.reason, IDENTITY_REJECT_REASONS, "reason");
  const note = optionalNote(data.note);
  await enforceRateLimit(adminUid, "adminWrite", now);
  const account = await adminAuth()
    .getUser(uid)
    .catch(() => null);
  if (!account) throw new HttpsError("not-found", "user-not-found");

  return db().runTransaction(async (tx) => {
    await refuseOwn(tx, adminUid, [uid]);
    const profileRef = db().collection("users").doc(uid);
    const [profile, check] = await Promise.all([tx.get(profileRef), tx.get(verificationRef(uid))]);
    if (!profile.exists) throw new HttpsError("not-found", "user-not-found");
    const before = Number(profile.get("verificationLevel") ?? 0);
    const was = String(check.get("status") ?? "none");
    const allowed = decision === "revoke" ? before >= 2 : was === "pending";
    if (!allowed) throw new HttpsError("failed-precondition", "already-decided");
    if (decision === "approve" && level1From(account) < 1) throw new HttpsError("failed-precondition", "level1-first");
    const status = decision === "approve" ? "approved" : decision === "reject" ? "rejected" : "revoked";
    // Taking Level 2 back works out Level 0 or 1 again from the account.
    const level = decision === "approve" ? 2 : decision === "revoke" ? level1From(account) : before;
    tx.set(
      verificationRef(uid),
      { uid, status, reason, decidedAt: FieldValue.serverTimestamp(), ...(check.exists ? {} : { createdAt: FieldValue.serverTimestamp() }) },
      { merge: true },
    );
    tx.set(reviewRef(uid), { reviewedBy: adminUid, note }, { merge: true });
    if (level !== before) tx.update(profileRef, { verificationLevel: level, updatedAt: FieldValue.serverTimestamp() });
    const entry = db().collection("admin_audit_logs").doc();
    notify(tx, { id: `identity_${entry.id}`, uid, type: "identity_result", params: {} });
    adminLog(tx, {
      adminUid,
      action: `identity_${decision}`,
      target: `traveler_verifications/${uid}`,
      targetUid: uid,
      before: `${was}, level ${before}`,
      after: `${status}, level ${level}`,
      reason,
      note,
    });
    return { status, verificationLevel: level };
  });
}

/** Account deletion. */
export async function deleteIdentityData(uid: string): Promise<void> {
  await reviewRef(uid).delete();
  await verificationRef(uid).delete();
}
