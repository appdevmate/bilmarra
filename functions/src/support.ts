/**
 * Help requests (SPEC 22-K, Phase 9). A person writes to the team from the
 * app; the answer comes back in the app. Suspended people can write too
 * (decision D4), and people without a profile: someone whose new account is
 * refused (rejoin.ts) must be able to ask why. The person never sees which admin answered.
 */
import { DocumentData, FieldValue, Transaction } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { adminInput, adminLog, invalid, refuseOwn, requireAdmin, requireId, requireOneOf } from "./admin_guard";
import { requireUid } from "./auth_guard";
import { SUPPORT_LIMITS, SUPPORT_TOPICS } from "./config";
import { authUser, db } from "./firebase";
import { notify } from "./notify";
import { enforceRateLimit } from "./rate_limit";

export const supportRef = (id: string): FirebaseFirestore.DocumentReference => db().collection("support_requests").doc(id);
const notFound = (): HttpsError => new HttpsError("not-found", "support-not-found");

function parseText(value: unknown, min: number = SUPPORT_LIMITS.textMin): string {
  if (typeof value !== "string") throw invalid("text");
  const text = value.replace(/[ \t]+/g, " ").replace(/\n{3,}/g, "\n\n").trim();
  if (text.length < min || text.length > SUPPORT_LIMITS.textMax) throw invalid("text");
  return text;
}

function addMessage(tx: Transaction, id: string, byRole: "person" | "admin", text: string): void {
  tx.create(supportRef(id).collection("messages").doc(), { byRole, text, createdAt: FieldValue.serverTimestamp() });
}

/**
 * Someone without a profile (a blocked phone or email, Phase 10) may ask one
 * question at a time, with a confirmed phone or email. A deleted account has
 * no sign-in any more, although its token still works for a short time.
 */
async function maxOpenFor(uid: string): Promise<number> {
  if ((await db().collection("users").doc(uid).get()).exists) return SUPPORT_LIMITS.maxOpen;
  const user = await authUser(uid);
  if (!user) throw new HttpsError("unauthenticated", "sign-in-required");
  if (!user.phoneNumber && !user.emailVerified) throw new HttpsError("failed-precondition", "confirm-contact-first");
  return 1;
}

/** createSupportRequest: a new question, maybe about one of their orders. */
export async function createSupportRequestHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ supportId: string }> {
  const uid = requireUid(request);
  const data = adminInput(request.data, ["topic", "text", "orderId"]);
  const topic = requireOneOf(data.topic, SUPPORT_TOPICS, "topic");
  const text = parseText(data.text);
  const orderId = data.orderId === undefined || data.orderId === null ? null : requireId(data.orderId, "orderId");
  await enforceRateLimit(uid, "createSupportRequest", now);
  const maxOpen = await maxOpenFor(uid);
  const ref = db().collection("support_requests").doc();
  await db().runTransaction(async (tx) => {
    const [open, about] = await Promise.all([
      tx.get(db().collection("support_requests").where("uid", "==", uid).where("status", "in", ["waiting", "answered"])),
      orderId ? tx.get(db().collection("trip_requests").doc(orderId)) : Promise.resolve(null),
    ]);
    if (open.size >= maxOpen) throw new HttpsError("resource-exhausted", "support-open-limit");
    // Someone else's order looks the same as a missing one.
    if (about && about.get("customerId") !== uid && about.get("travelerId") !== uid) {
      throw new HttpsError("not-found", "order-not-found");
    }
    tx.create(ref, {
      uid,
      topic,
      orderId,
      status: "waiting",
      messageCount: 1,
      closedAt: null,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    addMessage(tx, ref.id, "person", text);
  });
  return { supportId: ref.id };
}

/** replySupport: the person writes again on an open question. */
export async function replySupportHandler(request: CallableRequest<unknown>, now: Date = new Date()): Promise<{ sent: true }> {
  const uid = requireUid(request);
  const data = adminInput(request.data, ["supportId", "text"]);
  const id = requireId(data.supportId, "supportId");
  const text = parseText(data.text, 1);
  await enforceRateLimit(uid, "replySupport", now);
  await db().runTransaction(async (tx) => {
    const ticket = (await tx.get(supportRef(id))).data();
    if (!ticket || ticket.uid !== uid) throw notFound();
    requireOpen(ticket);
    addMessage(tx, id, "person", text);
    tx.update(supportRef(id), {
      status: "waiting",
      messageCount: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
  return { sent: true };
}

function requireOpen(ticket: DocumentData, limited = true): void {
  if (ticket.status === "closed") throw new HttpsError("failed-precondition", "support-closed");
  // The team can always answer.
  if (limited && Number(ticket.messageCount ?? 0) >= SUPPORT_LIMITS.maxMessages) {
    throw new HttpsError("resource-exhausted", "support-messages-limit");
  }
}

/** answerSupport: an admin answers. The person gets a notification without the text. */
export async function answerSupportHandler(request: CallableRequest<unknown>, now: Date = new Date()): Promise<{ sent: true }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["supportId", "text"]);
  const id = requireId(data.supportId, "supportId");
  const text = parseText(data.text, 1);
  await enforceRateLimit(adminUid, "adminWrite", now);
  await db().runTransaction(async (tx) => {
    const ticket = (await tx.get(supportRef(id))).data();
    if (!ticket) throw notFound();
    await refuseOwn(tx, adminUid, [ticket.uid]);
    requireOpen(ticket, false);
    addMessage(tx, id, "admin", text);
    tx.update(supportRef(id), {
      status: "answered",
      messageCount: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    });
    notify(tx, {
      id: `support_${id}_${Number(ticket.messageCount) + 1}`,
      uid: String(ticket.uid),
      type: "support_reply",
      params: { supportId: id },
    });
    adminLog(tx, {
      adminUid,
      action: "answer_support",
      target: `support_requests/${id}`,
      targetUid: String(ticket.uid),
      before: String(ticket.status),
      after: "answered",
    });
  });
  return { sent: true };
}

export async function closeSupportHandler(request: CallableRequest<unknown>, now: Date = new Date()): Promise<{ status: "closed" }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["supportId"]);
  const id = requireId(data.supportId, "supportId");
  await enforceRateLimit(adminUid, "adminWrite", now);
  await db().runTransaction(async (tx) => {
    const ticket = (await tx.get(supportRef(id))).data();
    if (!ticket) throw notFound();
    await refuseOwn(tx, adminUid, [ticket.uid]);
    if (ticket.status === "closed") return;
    tx.update(supportRef(id), {
      status: "closed",
      closedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    adminLog(tx, {
      adminUid,
      action: "close_support",
      target: `support_requests/${id}`,
      targetUid: String(ticket.uid),
      before: String(ticket.status),
      after: "closed",
    });
  });
  return { status: "closed" };
}

/** Account deletion. */
export async function deleteSupportData(uid: string): Promise<void> {
  const mine = await db().collection("support_requests").where("uid", "==", uid).get();
  for (const doc of mine.docs) await db().recursiveDelete(doc.ref);
}
