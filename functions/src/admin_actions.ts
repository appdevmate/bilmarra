/**
 * What an admin can change (Phase 9, ADR 0013 and 0014). Each change and its
 * log entry share one transaction; a repeat that changes nothing writes no
 * entry. Other people never learn the cause: they see "closed".
 */
import { DocumentData, FieldValue } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { isSuspendedStatus, statusRef } from "./account_status";
import {
  adminInput,
  adminLog,
  everybody,
  adminLook,
  invalid,
  optionalNote,
  refuseOwn,
  requireAdmin,
  requireId,
  requireNote,
  requireOneOf,
} from "./admin_guard";
import { REMOVAL_REASONS, REPORT_DECISIONS, SUSPEND_REASONS, TripStatus, WORD_LIMITS } from "./config";
import { adminAuth, authUser, db } from "./firebase";
import { deletePhoto } from "./images";
import { currentWords, normalizeWord, wordsRef } from "./moderation";
import { notify } from "./notify";
import { AFTER_PURCHASE, OrderStatus, findMove } from "./order_moves";
import { CLOSED, orderRef, prepareMove, writeMove } from "./order_writes";
import { avatarPath } from "./profile";
import { isVisibleStatus } from "./public_trip";
import { enforceRateLimit } from "./rate_limit";
import { liftRejoinBlock, rejoinBlocksOf, prepareRejoinBlocks } from "./rejoin";
import { markLooked, signalRef } from "./signals";
import { isLive, systemCancel } from "./requests";
import { endTrip } from "./trips";

const notFound = (what: string): HttpsError => new HttpsError("not-found", `${what}-not-found`);
const refused = (message: string): HttpsError => new HttpsError("failed-precondition", message);

/**
 * setSuspension: suspends a person or lifts it. The clean-up of trips,
 * requests and orders is started by the trigger on account_status.
 */
export async function setSuspensionHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ suspended: boolean }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["uid", "suspended", "reason", "note"]);
  const uid = requireId(data.uid, "uid");
  if (typeof data.suspended !== "boolean") throw invalid("suspended");
  const suspended = data.suspended;
  const reason = suspended ? requireOneOf(data.reason, SUSPEND_REASONS, "reason") : null;
  const note = requireNote(data.note);
  await enforceRateLimit(adminUid, "adminWrite", now);
  // Any other error than "no such user" stops here: without the account the
  // phone and email would stay free, and the admin check would be skipped.
  const account = await authUser(uid);
  if (account?.customClaims?.admin === true) throw new HttpsError("permission-denied", "target-is-admin");

  await db().runTransaction(async (tx) => {
    await refuseOwn(tx, adminUid, [uid]);
    const privateRef = db().collection("user_private").doc(uid);
    const [profile, status, own, blocked, signal] = await Promise.all([
      tx.get(db().collection("users").doc(uid)),
      tx.get(statusRef(uid)),
      tx.get(privateRef),
      rejoinBlocksOf(tx, uid),
      tx.get(signalRef(uid)),
    ]);
    if (!profile.exists) throw notFound("user");
    if (isSuspendedStatus(status) === suspended) return;
    const addBlocks = suspended && account ? await prepareRejoinBlocks(tx, account, reason) : null;
    tx.set(statusRef(uid), {
      suspended,
      reason,
      // null: nothing for the job to finish.
      cleanupDone: suspended ? false : null,
      updatedAt: FieldValue.serverTimestamp(),
    });
    // Phase 10 (D3): the phone and email cannot be used for a new account.
    if (!suspended) blocked.docs.forEach((d) => liftRejoinBlock(tx, d));
    addBlocks?.();
    // Decided: the person leaves the "To check" page (Phase 10, D2).
    if (suspended) markLooked(tx, signal);
    // The person's own banner: the reason group and the time, no note.
    if (own.exists) {
      tx.update(privateRef, { suspension: suspended ? { reason, at: FieldValue.serverTimestamp() } : null });
    }
    tx.create(db().collection("sanctions").doc(), {
      uid,
      action: suspended ? "suspended" : "lifted",
      reason,
      note,
      hasNote: note !== null,
      adminUid,
      at: FieldValue.serverTimestamp(),
    });
    adminLog(tx, {
      adminUid,
      action: suspended ? "suspend" : "lift_suspension",
      target: `users/${uid}`,
      targetUid: uid,
      before: suspended ? "active" : "suspended",
      after: suspended ? "suspended" : "active",
      reason,
      note,
    });
  });
  return { suspended };
}

/**
 * Account deletion: the free notes about the person go, in the sanctions and
 * in the admin log. Ids, reason groups and dates stay.
 */
export async function clearAdminNotes(uid: string): Promise<void> {
  const [sanctions, log] = await Promise.all([
    db().collection("sanctions").where("uid", "==", uid).get(),
    db().collection("admin_audit_logs").where("targetUids", "array-contains", uid).get(),
  ]);
  for (const doc of log.docs) {
    if (doc.get("note") !== null) await doc.ref.update({ note: null, hasNote: false });
  }
  // The history itself stays 12 months more (D1). A second run after a
  // failed deletion must not start the 12 months again.
  for (const doc of sanctions.docs) {
    await doc.ref.update({
      note: null,
      hasNote: false,
      accountDeletedAt: (doc.get("accountDeletedAt") as unknown) ?? FieldValue.serverTimestamp(),
    });
  }
}

/** clearProfileContent: removes a bad photo or bio. */
export async function clearProfileContentHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ cleared: true }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["uid", "field", "reason", "note"]);
  const uid = requireId(data.uid, "uid");
  const field = requireOneOf(data.field, ["photo", "bio"] as const, "field");
  const reason = requireOneOf(data.reason, REMOVAL_REASONS, "reason");
  const note = optionalNote(data.note);
  await enforceRateLimit(adminUid, "adminWrite", now);
  const key = field === "photo" ? "photoPath" : "bio";
  await db().runTransaction(async (tx) => {
    await refuseOwn(tx, adminUid, [uid]);
    const profile = await tx.get(db().collection("users").doc(uid));
    if (!profile.exists) throw notFound("user");
    if ((profile.get(key) ?? null) === null) return;
    tx.update(profile.ref, { [key]: null, updatedAt: FieldValue.serverTimestamp() });
    adminLog(tx, {
      adminUid,
      action: `clear_${field}`,
      target: `users/${uid}`,
      targetUid: uid,
      before: "set",
      after: "empty",
      reason,
      note,
    });
  });
  // The path is already gone; a repeat deletes a file that was left.
  if (field === "photo") await deletePhoto(avatarPath(uid));
  return { cleared: true };
}

/** adminCancelTrip: removes an open trip that breaks the rules (D3). */
export async function adminCancelTripHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: "cancelled" }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["tripId", "reason", "note"]);
  const tripId = requireId(data.tripId, "tripId");
  const reason = requireOneOf(data.reason, REMOVAL_REASONS, "reason");
  const note = optionalNote(data.note);
  await enforceRateLimit(adminUid, "adminWrite", now);
  await db().runTransaction(async (tx) => {
    const ref = db().collection("trips").doc(tripId);
    const trip = (await tx.get(ref)).data();
    if (!trip) throw notFound("trip");
    await refuseOwn(tx, adminUid, [trip.travelerId]);
    if (trip.status === "cancelled") return;
    if (!isVisibleStatus(trip.status)) throw refused("trip-ended");
    const bought = await tx.get(
      db()
        .collection("orders")
        .where("tripId", "==", tripId)
        .where("status", "in", [...AFTER_PURCHASE, "disputed"])
        .limit(1),
    );
    if (!bought.empty) throw refused("has-purchased-orders");
    endTrip(tx, ref, trip.status as TripStatus, "admin");
    notify(tx, { id: `trip_removed_${tripId}`, uid: String(trip.travelerId), type: "trip_removed", params: { tripId } });
    adminLog(tx, {
      adminUid,
      action: "cancel_trip",
      target: `trips/${tripId}`,
      targetUid: String(trip.travelerId),
      before: String(trip.status),
      after: "cancelled",
      reason,
      note,
    });
  });
  return { status: "cancelled" };
}

/** adminCancelRequest: an open request, or an order before purchase (M22). */
export async function adminCancelRequestHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: "cancelled" }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["requestId", "reason", "note"]);
  const requestId = requireId(data.requestId, "requestId");
  const reason = requireOneOf(data.reason, REMOVAL_REASONS, "reason");
  const note = optionalNote(data.note);
  await enforceRateLimit(adminUid, "adminWrite", now);
  await db().runTransaction(async (tx) => {
    const ref = db().collection("trip_requests").doc(requestId);
    const [snap, orderSnap] = await Promise.all([tx.get(ref), tx.get(orderRef(requestId))]);
    const item: DocumentData | undefined = snap.data();
    if (!item) throw notFound("request");
    await refuseOwn(tx, adminUid, [item.customerId, item.travelerId]);
    const order = orderSnap.data();
    const before = String(order?.status ?? item.status);
    if (before === "cancelled") return;
    if (order) {
      if (!findMove("adminCancel", order.status as OrderStatus, "admin", "cancelled")) throw refused("move-not-allowed");
      // Shown as a system close: nobody learns that an admin did it, or why.
      const prepared = await prepareMove(tx, requestId, order, {
        to: "cancelled",
        byRole: "system",
        actorUid: adminUid,
        now,
        reason: CLOSED,
        closeReason: CLOSED,
        auditReason: "admin_cancelled",
      });
      writeMove(tx, requestId, prepared);
    } else {
      if (!isLive(item.status)) throw refused("not-open");
      await systemCancel(tx, ref, item, "suspension", { actorUid: adminUid, now, hiddenCause: "admin_cancelled" });
    }
    adminLog(tx, {
      adminUid,
      action: "cancel_request",
      target: `trip_requests/${requestId}`,
      targetUid: String(item.customerId),
      targetUids: everybody([item.customerId, item.travelerId]),
      before,
      after: "cancelled",
      reason,
      note,
    });
  });
  return { status: "cancelled" };
}

/** decideReport: closes a report. Any action on the target is separate. */
export async function decideReportHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: string }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["reportId", "decision", "note"]);
  const reportId = requireId(data.reportId, "reportId");
  const decision = requireOneOf(data.decision, REPORT_DECISIONS, "decision");
  const note = requireNote(data.note);
  await enforceRateLimit(adminUid, "adminWrite", now);
  await db().runTransaction(async (tx) => {
    const ref = db().collection("reports").doc(reportId);
    const report = (await tx.get(ref)).data();
    if (!report) throw notFound("report");
    await refuseOwn(tx, adminUid, [report.reportedUid, report.reporterId]);
    if (report.status === decision) return;
    if (report.status !== "open") throw refused("already-decided");
    tx.update(ref, { status: decision, decidedAt: FieldValue.serverTimestamp() });
    adminLog(tx, {
      adminUid,
      action: "decide_report",
      target: `reports/${reportId}`,
      targetUid: typeof report.reportedUid === "string" ? report.reportedUid : null,
      hiddenFor: everybody([report.reporterId]),
      before: "open",
      after: decision,
      note,
    });
  });
  return { status: decision };
}

function parseWords(value: unknown, field: string): string[] {
  if (!Array.isArray(value) || value.length > WORD_LIMITS.maxWords) throw invalid(field);
  const seen = new Map<string, string>();
  for (const raw of value) {
    if (typeof raw !== "string") throw invalid(field);
    const word = raw.trim().replace(/\s+/g, " ");
    if (word.length < WORD_LIMITS.min || word.length > WORD_LIMITS.max || !/\p{L}/u.test(word)) throw invalid(field);
    if (!seen.has(normalizeWord(word))) seen.set(normalizeWord(word), word);
  }
  return [...seen.values()];
}

/** updateBlockedWords: replaces both lists. */
export async function updateBlockedWordsHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ refuse: number; check: number }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["refuse", "check"]);
  const refuse = parseWords(data.refuse, "refuse");
  const check = parseWords(data.check, "check");
  await enforceRateLimit(adminUid, "adminWrite", now);
  const change = (name: string, before: string[], after: string[]): string =>
    `${name}: +${after.filter((w) => !before.includes(w)).length} -${before.filter((w) => !after.includes(w)).length}`;
  await db().runTransaction(async (tx) => {
    const old = await currentWords(tx);
    if (JSON.stringify(old) === JSON.stringify({ refuse, check })) return;
    tx.set(wordsRef(), { refuse, check, updatedAt: FieldValue.serverTimestamp() });
    adminLog(tx, {
      adminUid,
      action: "update_words",
      target: "moderation/words",
      before: `refuse ${old.refuse.length}, check ${old.check.length}`,
      after: `${change("refuse", old.refuse, refuse)}, ${change("check", old.check, check)}`,
    });
  });
  return { refuse: refuse.length, check: check.length };
}

/**
 * updateSettings: invite codes only. International trips and restricted
 * categories cannot be switched on here (legal review first, SPEC 20, 21).
 */
export async function updateSettingsHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ referralEnabled: boolean }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["referralEnabled"]);
  if (typeof data.referralEnabled !== "boolean") throw invalid("referralEnabled");
  const referralEnabled = data.referralEnabled;
  await enforceRateLimit(adminUid, "adminWrite", now);
  await db().runTransaction(async (tx) => {
    const ref = db().collection("app_settings").doc("public");
    const before = (await tx.get(ref)).get("referralEnabled") !== false;
    if (before === referralEnabled) return;
    tx.set(ref, { referralEnabled }, { merge: true });
    adminLog(tx, {
      adminUid,
      action: "update_settings",
      target: "app_settings/public",
      before: before ? "on" : "off",
      after: referralEnabled ? "on" : "off",
    });
  });
  return { referralEnabled };
}

/** adminRevealContact: email and phone of one person. Logged first. */
export async function adminRevealContactHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ email: string | null; phone: string | null }> {
  const adminUid = await requireAdmin(request);
  const uid = requireId(adminInput(request.data, ["uid"]).uid, "uid");
  await refuseOwn(null, adminUid, [uid]);
  await enforceRateLimit(adminUid, "adminRevealContact", now);
  await adminLook({ adminUid, action: "view_contact", target: `users/${uid}`, targetUid: uid });
  const account = await adminAuth()
    .getUser(uid)
    .catch(() => null);
  if (!account) throw notFound("user");
  return { email: account.email ?? null, phone: account.phoneNumber ?? null };
}
