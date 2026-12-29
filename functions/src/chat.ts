/**
 * Phase 6: chat between the two people of a request (SPEC 14;
 * docs/plans/phase-6-plan.md v2.1, owner approved 21 Dec 2026; ADR 0009).
 *
 * Clients never write chat documents (firestore.rules). They read live with
 * listeners. Every write is here:
 *   sendMessage           text, photo or receipt photo (D2 limits, D4 photos)
 *   markConversationRead  unread counts and read receipts
 *   sharePhone            the caller's own number, only after the fee is agreed
 *   stopSharingPhone      removes it
 *   blockUser             D3: closes the chats and requests between the two
 *   unblockUser           removes a block (nothing reopens)
 * Conversation reports are in discovery.ts (reportContent).
 *
 * A request that is missing and one the caller is not a party of give the
 * same error, so request ids cannot be probed.
 */
import { randomBytes } from "node:crypto";

import { DocumentData, FieldPath, FieldValue, Transaction } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";

import { readPerson, requireActive } from "./account_status";
import { requireUid } from "./auth_guard";
import { CHAT_LIMITS, CLIENT_MESSAGE_ID, IMAGE_LIMITS, LIVE_REQUEST_STATUSES } from "./config";
import {
  blockId,
  blockRef,
  chatStateRef,
  closeChat,
  conversationRef,
  newConversation,
  sharedPhoneRef,
} from "./conversations";
import { adminAuth, db } from "./firebase";
import { isFinalOrder } from "./order_moves";
import { orderRef } from "./order_writes";
import { refuseCodeInCustomerText } from "./orders";
import { clearSlot, deletePhoto, preparePhoto, savePhoto } from "./images";
import { enforceRateLimit } from "./rate_limit";
import { isLive, parseRequestId, roleOf, systemCancel } from "./requests";
import { hasContactOrLink } from "./validation";

function invalid(field: string): HttpsError {
  return new HttpsError("invalid-argument", `invalid-${field}`);
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function checkKeys(data: Record<string, unknown>, allowed: readonly string[]): void {
  for (const key of Object.keys(data)) {
    if (!allowed.includes(key)) throw invalid(key);
  }
}

function notFound(): HttpsError {
  return new HttpsError("not-found", "request-not-found");
}

function chatClosed(): HttpsError {
  return new HttpsError("failed-precondition", "chat-closed");
}

/**
 * A new, random path for each send: two sends of the same message never
 * write the same file, so a stored photo can never be swapped later.
 */
export const chatPhotoPath = (requestId: string, messageId: string, suffix = randomBytes(6).toString("hex")): string =>
  `chat_photos/${requestId}/${messageId}_${suffix}.jpg`;

interface ChatContext {
  requestId: string;
  request: DocumentData;
  conversation: DocumentData;
  /** The conversation is missing (request made before Phase 6). */
  missing: boolean;
  otherId: string;
  role: "customer" | "traveler";
  /** Either person blocked the other. */
  blocked: boolean;
  /** The order of an agreed request (Phase 7). */
  order: DocumentData | undefined;
}

export interface ChatAccess {
  /** Messages can be sent. */
  open: boolean;
  /** The traveler can send a receipt photo. */
  receipt: boolean;
  /** A person can share their own number. */
  sharePhone: boolean;
}

/**
 * The one place that says what a chat allows now (BLM-T-0073). A closed
 * chat stays closed, whatever the order says later (unblock, withdrawn
 * problem). Receipts and numbers need an order that has not ended.
 */
export function chatAccess(
  role: "customer" | "traveler",
  request: DocumentData,
  order: DocumentData | undefined,
  conversation: DocumentData,
  blocked: boolean,
): ChatAccess {
  const open = conversation.state === "open" && !blocked;
  const running = request.status === "quote_accepted" && order !== undefined && !isFinalOrder(order.status);
  return { open, receipt: open && running && role === "traveler", sharePhone: open && running };
}

/**
 * Reads the request, its conversation, the caller's profile and the blocks
 * between the two (reads only). When the request was made before Phase 6,
 * `missing` is true and the caller writes it with ensureConversation()
 * after its own reads (transactions read everything first).
 */
async function readChat(
  tx: Transaction,
  uid: string,
  requestId: string,
  options: { needActiveProfile: boolean },
): Promise<ChatContext> {
  const firestore = db();
  const [requestSnap, convSnap, profile] = await Promise.all([
    tx.get(firestore.collection("trip_requests").doc(requestId)),
    tx.get(conversationRef(requestId)),
    readPerson(tx, uid),
  ]);
  const request = requestSnap.data();
  const role = request ? roleOf(request, uid) : null;
  if (!request || !role) throw notFound();
  if (options.needActiveProfile) requireActive(profile);
  let conversation = convSnap.data();
  const missing = !conversation;
  if (!conversation) {
    conversation = newConversation(requestId, request);
    if (!isLive(request.status)) conversation.state = "read_only";
  }
  const otherId = String(role === "customer" ? request.travelerId : request.customerId);
  const [iBlocked, blockedMe, orderSnap] = await Promise.all([
    tx.get(blockRef(uid, otherId)),
    tx.get(blockRef(otherId, uid)),
    request.status === "quote_accepted" ? tx.get(orderRef(requestId)) : Promise.resolve(null),
  ]);
  return {
    requestId,
    request,
    conversation,
    missing,
    otherId,
    role,
    blocked: iBlocked.exists || blockedMe.exists,
    order: orderSnap?.data(),
  };
}

/** Writes the conversation of a pre-Phase 6 request (after all reads). */
function ensureConversation(tx: Transaction, ctx: ChatContext): void {
  if (ctx.missing) tx.set(conversationRef(ctx.requestId), ctx.conversation);
}

function previewOf(kind: string, text: string | null): string | null {
  if (kind !== "text" || text === null) return null; // the app shows "Photo" / "Number shared"
  return text.length > CHAT_LIMITS.previewMax ? `${text.slice(0, CHAT_LIMITS.previewMax - 1)}…` : text;
}

/** Adds one unread message for `uid` on `requestId` (writes only). */
function addUnread(tx: Transaction, requestId: string, uid: string): void {
  tx.update(conversationRef(requestId), { [`unread.${uid}`]: FieldValue.increment(1) });
  tx.set(
    chatStateRef(uid),
    { unreadTotal: FieldValue.increment(1), unreadBy: { [requestId]: FieldValue.increment(1) } },
    { merge: true },
  );
}

// ------------------------------------------------------------ sendMessage

export interface SendMessageInput {
  requestId: string;
  clientMessageId: string;
  kind: "text" | "photo" | "receipt";
  text: string | null;
}

export function parseSendMessageInput(data: unknown): SendMessageInput {
  if (!isRecord(data)) throw invalid("input");
  checkKeys(data, ["requestId", "clientMessageId", "kind", "text"]);
  const requestId = parseRequestId(data);
  const { clientMessageId, kind } = data;
  if (typeof clientMessageId !== "string" || !CLIENT_MESSAGE_ID.test(clientMessageId)) {
    throw invalid("clientMessageId");
  }
  if (kind !== "text" && kind !== "photo" && kind !== "receipt") throw invalid("kind");
  let text: string | null = null;
  if (data.text !== undefined && data.text !== null) {
    if (typeof data.text !== "string") throw invalid("text");
    // Keep line breaks, squeeze spaces, trim the ends.
    text = data.text.replace(/[ \t]+/g, " ").replace(/\n{3,}/g, "\n\n").trim();
    if (text.length === 0) text = null;
  }
  const max = kind === "text" ? CHAT_LIMITS.textMax : CHAT_LIMITS.captionMax;
  if (kind === "text" && text === null) throw invalid("text");
  if (text !== null && text.length > max) throw invalid("text");
  // D2: numbers, emails and links typed in chat are refused (one path for
  // phone numbers: Share my number). Soft check (BLM-R-0009).
  if (text !== null && hasContactOrLink(text)) throw new HttpsError("invalid-argument", "contact-info");
  return { requestId, clientMessageId, kind, text };
}

/**
 * sendMessage: one message from a party of the request. The message id is
 * `{uid}_{clientMessageId}`, so a retry or a double tap sends it once.
 * A photo always comes from the caller's chat upload slot (never a path
 * from the app) and is re-encoded before anything is written.
 */
export async function sendMessageHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ messageId: string }> {
  const uid = requireUid(request);
  const input = parseSendMessageInput(request.data);
  const messageId = `${uid}_${input.clientMessageId}`;
  const messageRef = conversationRef(input.requestId).collection("messages").doc(messageId);

  // A retry of a message that is already stored costs no rate limit.
  if ((await messageRef.get()).exists) return { messageId };

  await enforceRateLimit(uid, "sendMessage_min", now);
  await enforceRateLimit(uid, "sendMessage_day", now);
  const hasPhoto = input.kind !== "text";
  // Cheap party check before any photo work or Storage write; the full
  // checks run again in the transaction.
  if (hasPhoto) {
    const requestSnap = await db().collection("trip_requests").doc(input.requestId).get();
    const data = requestSnap.data();
    if (!data || !roleOf(data, uid)) throw notFound();
  }
  const photo = hasPhoto
    ? await (async () => {
        await enforceRateLimit(uid, "sendPhoto_day", now);
        return preparePhoto(
          "chat",
          uid,
          {
            maxBytes: CHAT_LIMITS.photoMaxBytes,
            maxAgeHours: CHAT_LIMITS.uploadSlotMaxAgeHours,
            maxSide: IMAGE_LIMITS.maxSide,
          },
          now,
        );
      })()
    : null;
  const photoPath = photo ? chatPhotoPath(input.requestId, messageId) : null;
  if (photo && photoPath) await savePhoto(photoPath, photo.jpeg);

  let stored = true;
  try {
    await db().runTransaction(async (tx) => {
      stored = true;
      const ctx = await readChat(tx, uid, input.requestId, { needActiveProfile: true });
      const existing = await tx.get(messageRef);
      // Sent twice at the same moment: the first one is kept. This call's
      // own photo (a different path) is removed below.
      if (existing.exists) {
        stored = false;
        return;
      }
      const access = chatAccess(ctx.role, ctx.request, ctx.order, ctx.conversation, ctx.blocked);
      if (!access.open) throw chatClosed();
      if (input.kind === "receipt" && !access.receipt) {
        throw new HttpsError("failed-precondition", "receipt-not-allowed");
      }
      // Only the customer's text: a refusal would tell the traveler that a
      // guessed delivery code was right.
      if (ctx.role === "customer") {
        await refuseCodeInCustomerText(tx, input.requestId, ctx.order, input.text, now);
      }
      ensureConversation(tx, ctx);
      tx.create(messageRef, {
        senderId: uid,
        kind: input.kind,
        text: input.text,
        photoPath,
        deleted: false,
        createdAt: FieldValue.serverTimestamp(),
      });
      tx.update(conversationRef(input.requestId), {
        lastMessage: { preview: previewOf(input.kind, input.text), kind: input.kind, senderId: uid },
        lastMessageAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      addUnread(tx, input.requestId, ctx.otherId);
    });
  } catch (error) {
    // Nothing points at this call's photo: remove it.
    if (photoPath) await deletePhoto(photoPath);
    throw error;
  }
  if (!stored && photoPath) await deletePhoto(photoPath);
  if (photo) await clearSlot(photo);
  return { messageId };
}

// --------------------------------------------------- markConversationRead

/**
 * markConversationRead: the caller has seen every message. Their unread
 * count goes to 0 (and comes off their total) and `lastReadAt` moves on,
 * which gives the other person "Seen". Does nothing when nothing is unread.
 */
export async function markConversationReadHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ unread: 0 }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId"]);
  const requestId = parseRequestId(request.data);
  await enforceRateLimit(uid, "markConversationRead", now);

  await db().runTransaction(async (tx) => {
    const [convSnap, stateSnap] = await Promise.all([tx.get(conversationRef(requestId)), tx.get(chatStateRef(uid))]);
    const conv = convSnap.data();
    const parties = Array.isArray(conv?.participantIds) ? (conv.participantIds as unknown[]) : [];
    if (!conv || !parties.includes(uid)) throw notFound();
    const unread = Number((conv.unread as Record<string, unknown> | undefined)?.[uid] ?? 0);
    const unreadBy = (stateSnap.get("unreadBy") ?? {}) as Record<string, unknown>;
    const counted = Number(unreadBy[requestId] ?? 0);
    if (!(unread > 0) && !(counted > 0)) return;
    tx.update(conversationRef(requestId), {
      [`unread.${uid}`]: 0,
      [`lastReadAt.${uid}`]: FieldValue.serverTimestamp(),
    });
    // The total is rebuilt from the other chats' counts, so it repairs
    // itself if the two counters ever differ.
    const rest = Object.entries(unreadBy)
      .filter(([id]) => id !== requestId)
      .reduce((sum, [, n]) => sum + Math.max(0, Number(n) || 0), 0);
    tx.set(
      chatStateRef(uid),
      {
        unreadTotal: rest,
        unreadBy: { [requestId]: FieldValue.delete() },
      },
      { merge: true },
    );
  });
  return { unread: 0 };
}

// ------------------------------------------------- share / stop sharing

/**
 * sharePhone: the caller shares THEIR OWN number (read on the server from
 * the caller's own Auth account, never from input) with the other person of an agreed
 * request (owner rule; D2). The number is stored only in
 * conversations/{id}/shared_phones/{uid}; the message says only that a
 * number was shared. Never logged.
 */
export async function sharePhoneHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ shared: true }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId"]);
  const requestId = parseRequestId(request.data);
  await enforceRateLimit(uid, "sharePhone", now);
  // The verified number on the caller's own sign-in account (Phase 2).
  const phone = (await adminAuth().getUser(uid)).phoneNumber ?? null;

  try {
    await db().runTransaction(async (tx) => {
      const ctx = await readChat(tx, uid, requestId, { needActiveProfile: true });
      const access = chatAccess(ctx.role, ctx.request, ctx.order, ctx.conversation, ctx.blocked);
      if (!access.open) throw chatClosed();
      if (!access.sharePhone) throw new HttpsError("failed-precondition", "not-agreed");
      if (phone === null || phone.length === 0) {
        throw new HttpsError("failed-precondition", "phone-required");
      }
      const shared = (ctx.conversation.phoneShared as Record<string, unknown> | undefined)?.[uid] === true;
      if (shared) return;
      const messageRef = conversationRef(requestId).collection("messages").doc();
      ensureConversation(tx, ctx);
      tx.set(sharedPhoneRef(requestId, uid), { uid, phone, sharedAt: FieldValue.serverTimestamp() });
      tx.create(messageRef, {
        senderId: uid,
        kind: "phone",
        text: null,
        photoPath: null,
        deleted: false,
        createdAt: FieldValue.serverTimestamp(),
      });
      tx.update(conversationRef(requestId), {
        [`phoneShared.${uid}`]: true,
        lastMessage: { preview: null, kind: "phone", senderId: uid },
        lastMessageAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      addUnread(tx, requestId, ctx.otherId);
      chatAudit(tx, "phone_shared", requestId, uid);
    });
  } catch (error) {
    // Error codes only: never the request, the user or the number.
    if (!(error instanceof HttpsError)) {
      const code = (error as { code?: unknown }).code;
      logger.warn("sharePhone failed", { code: typeof code === "string" || typeof code === "number" ? code : "unknown" });
    }
    throw error;
  }
  return { shared: true };
}

/** stopSharingPhone: removes the caller's shared number from the chat. */
export async function stopSharingPhoneHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ shared: false }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId"]);
  const requestId = parseRequestId(request.data);
  await enforceRateLimit(uid, "stopSharingPhone", now);

  await db().runTransaction(async (tx) => {
    // A suspended user can still take their number back.
    const ctx = await readChat(tx, uid, requestId, { needActiveProfile: false });
    ensureConversation(tx, ctx);
    tx.delete(sharedPhoneRef(requestId, uid));
    if ((ctx.conversation.phoneShared as Record<string, unknown> | undefined)?.[uid] === true) {
      tx.update(conversationRef(requestId), {
        [`phoneShared.${uid}`]: false,
        updatedAt: FieldValue.serverTimestamp(),
      });
      chatAudit(tx, "phone_unshared", requestId, uid);
    }
  });
  return { shared: false };
}

// ------------------------------------------------------- block / unblock

/**
 * blockUser (D3). Input is a request id only: the other person comes from
 * the request, so nobody can block (or probe) a raw user id. The block
 * document is written first and every chat between the two becomes
 * read-only; then each open request between them is cancelled with the
 * neutral reason `closed`, and each order follows the "System events" table
 * (cancelled before purchase, on hold after it: BLM-D-0017 D4). The real
 * reason and the actor are kept in audit_log for admins only.
 */
export async function blockUserHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ blockId: string }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId"]);
  const requestId = parseRequestId(request.data);
  await enforceRateLimit(uid, "blockUser", now);

  const firestore = db();
  const otherId = await firestore.runTransaction(async (tx) => {
    const ctx = await readChat(tx, uid, requestId, { needActiveProfile: false });
    const [existing, otherProfile] = await Promise.all([
      tx.get(blockRef(uid, ctx.otherId)),
      tx.get(firestore.collection("users").doc(ctx.otherId)),
    ]);
    ensureConversation(tx, ctx);
    if (!existing.exists) {
      tx.create(blockRef(uid, ctx.otherId), {
        uid,
        blockedUid: ctx.otherId,
        blockedSummary: { displayName: String(otherProfile.get("displayName") ?? "") },
        createdAt: FieldValue.serverTimestamp(),
      });
      chatAudit(tx, "blocked", requestId, uid);
    }
    return ctx.otherId;
  });

  // Every request between the two (either side), each in its own
  // transaction that reads it again (like the suspension sync).
  const pairs: [string, string][] = [
    [uid, otherId],
    [otherId, uid],
  ];
  for (const [customerId, travelerId] of pairs) {
    const snap = await firestore
      .collection("trip_requests")
      .where("customerId", "==", customerId)
      .where("travelerId", "==", travelerId)
      .get();
    for (const doc of snap.docs) {
      await firestore.runTransaction(async (tx) => {
        const fresh = await tx.get(doc.ref);
        const data = fresh.data();
        if (!data) return;
        if (isLive(data.status)) {
          await systemCancel(tx, doc.ref, data, "block", { actorUid: uid, now });
        } else {
          closeChat(tx, doc.id, data);
        }
      });
    }
  }
  return { blockId: blockId(uid, otherId) };
}

const BLOCK_ID = /^[A-Za-z0-9]{1,128}_[A-Za-z0-9]{1,128}$/;

/** unblockUser: removes the caller's own block. Nothing is reopened. */
export async function unblockUserHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ unblocked: true }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["blockId"]);
  const id = request.data.blockId;
  if (typeof id !== "string" || !BLOCK_ID.test(id)) throw invalid("blockId");
  await enforceRateLimit(uid, "unblockUser", now);
  await db().runTransaction(async (tx) => {
    const ref = db().collection("blocks").doc(id);
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get("uid") !== uid) throw new HttpsError("not-found", "block-not-found");
    tx.delete(ref);
    tx.create(db().collection("audit_log").doc(), {
      type: "chat",
      action: "unblocked",
      requestId: null,
      actorUid: uid,
      at: FieldValue.serverTimestamp(),
    });
  });
  return { unblocked: true };
}

/** Audit entry for a chat action: never text, photos or numbers. */
function chatAudit(tx: Transaction, action: string, requestId: string, actorUid: string): void {
  tx.create(db().collection("audit_log").doc(), {
    type: "chat",
    action,
    requestId,
    actorUid,
    at: FieldValue.serverTimestamp(),
  });
}

// ------------------------------------------------------- account deletion

/**
 * Account deletion (plan v2.1 section 4). Runs after deleteRequestData,
 * which already closed every chat of the user's requests. For each of the
 * user's conversations: their messages lose text and photo (`deleted`),
 * their photo files are removed, a last-message preview they wrote is
 * cleared, their shared number is removed. Then their blocks (both ways),
 * chat_state and upload slot. Report evidence is kept for moderation
 * (legal hold, ADR 0009). Paged, BulkWriter.
 */
export async function deleteChatData(uid: string, pageSize = 100): Promise<number> {
  const firestore = db();
  const writer = firestore.bulkWriter();
  let scrubbed = 0;
  let last: FirebaseFirestore.QueryDocumentSnapshot | null = null;
  for (let pass = 0; pass < 200; pass++) {
    let query = firestore
      .collection("conversations")
      .where("participantIds", "array-contains", uid)
      .orderBy(FieldPath.documentId())
      .limit(pageSize);
    if (last) query = query.startAfter(last);
    const page = await query.get();
    if (page.empty) break;
    for (const conv of page.docs) {
      const mine = await conv.ref.collection("messages").where("senderId", "==", uid).get();
      for (const message of mine.docs) {
        void writer.update(message.ref, { text: null, photoPath: null, deleted: true });
        scrubbed++;
      }
      const lastMessage = conv.get("lastMessage") as Record<string, unknown> | null | undefined;
      const update: DocumentData = { state: "read_only", closedReason: "closed", [`phoneShared.${uid}`]: false };
      if (lastMessage?.senderId === uid) update.lastMessage = { preview: null, kind: lastMessage.kind ?? "text", senderId: uid, deleted: true };
      void writer.update(conv.ref, update);
      void writer.delete(sharedPhoneRef(conv.id, uid));
      await Promise.all(mine.docs.filter((m) => m.get("photoPath")).map((m) => deletePhoto(String(m.get("photoPath")))));
    }
    last = page.docs[page.docs.length - 1];
    if (page.size < pageSize) break;
  }
  for (const field of ["uid", "blockedUid"] as const) {
    const blocks = await firestore.collection("blocks").where(field, "==", uid).get();
    for (const b of blocks.docs) void writer.delete(b.ref);
  }
  void writer.delete(chatStateRef(uid));
  await writer.close();
  return scrubbed;
}

/** Statuses whose chat is open (plan D1); used by tests and docs. */
export const CHAT_OPEN_STATUSES = LIVE_REQUEST_STATUSES;
