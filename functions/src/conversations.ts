/**
 * Conversation helpers shared by requests.ts and chat.ts (Phase 6,
 * docs/adr/0009). Write-only helpers: they can run after the reads of any
 * transaction, so every request close path closes the chat in the same
 * transaction (plan v2.1 section 4).
 *
 * conversations/{requestId} is made with the request (createRequest) and
 * read by the two people only. Its `state` is the one place that says
 * whether the chat is open: request close, block, suspension, account
 * deletion and (Phase 7) order end set it to `read_only` with the neutral
 * reason `closed`, so the blocked person cannot tell a block from a close.
 *
 * Shared phone numbers live only in conversations/{id}/shared_phones/{uid}
 * (never in a message, preview, report, audit entry or log). Closing the
 * chat deletes both, by their known ids, without a read.
 */
import { DocumentData, FieldValue, Transaction } from "firebase-admin/firestore";

import { CHAT_LIMITS } from "./config";
import { db } from "./firebase";

export const CHAT_CLOSED_REASON = "closed";

export const conversationRef = (requestId: string): FirebaseFirestore.DocumentReference =>
  db().collection("conversations").doc(requestId);

export const sharedPhoneRef = (requestId: string, uid: string): FirebaseFirestore.DocumentReference =>
  conversationRef(requestId).collection("shared_phones").doc(uid);

export const chatStateRef = (uid: string): FirebaseFirestore.DocumentReference =>
  db().collection("chat_state").doc(uid);

/** Block document id: the blocker first. */
export const blockId = (uid: string, otherUid: string): string => `${uid}_${otherUid}`;

export const blockRef = (uid: string, otherUid: string): FirebaseFirestore.DocumentReference =>
  db().collection("blocks").doc(blockId(uid, otherUid));

/** The fields of a new, empty, open conversation for a request. */
export function newConversation(requestId: string, data: DocumentData): DocumentData {
  const customerId = String(data.customerId);
  const travelerId = String(data.travelerId);
  return {
    requestId,
    tripId: String(data.tripId),
    customerId,
    travelerId,
    participantIds: [customerId, travelerId],
    state: "open",
    closedReason: null,
    lastMessage: null,
    lastMessageAt: null,
    unread: { [customerId]: 0, [travelerId]: 0 },
    lastReadAt: { [customerId]: null, [travelerId]: null },
    phoneShared: { [customerId]: false, [travelerId]: false },
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  };
}

/**
 * Makes the chat of a request read-only and removes both shared numbers.
 * Writes only (merge), so it also repairs a request made before Phase 6
 * that has no conversation yet: the parties and ids are written too.
 */
export function closeChat(tx: Transaction, requestId: string, data: DocumentData): void {
  const customerId = String(data.customerId);
  const travelerId = String(data.travelerId);
  tx.set(
    conversationRef(requestId),
    {
      requestId,
      tripId: String(data.tripId),
      customerId,
      travelerId,
      participantIds: [customerId, travelerId],
      state: "read_only",
      closedReason: CHAT_CLOSED_REASON,
      phoneShared: { [customerId]: false, [travelerId]: false },
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
  tx.delete(sharedPhoneRef(requestId, customerId));
  tx.delete(sharedPhoneRef(requestId, travelerId));
}

// ------------------------------------------------------- report evidence

export interface EvidenceMessage {
  id: string;
  senderId: string;
  kind: string;
  text: string | null;
  photoPath: string | null;
  createdAt: unknown;
}

/**
 * The last messages of a conversation, copied into a report so the
 * reported person cannot change what was reported. Phone messages carry
 * no number (it is never in a message).
 */
export async function conversationEvidence(requestId: string): Promise<EvidenceMessage[]> {
  const [snap, request] = await Promise.all([
    conversationRef(requestId)
      .collection("messages")
      .orderBy("createdAt", "desc")
      .limit(CHAT_LIMITS.reportEvidenceMax)
      .get(),
    db().collection("trip_requests").doc(requestId).get(),
  ]);
  const messages: EvidenceMessage[] = snap.docs.map((d) => ({
    id: d.id,
    senderId: String(d.get("senderId") ?? ""),
    kind: String(d.get("kind") ?? ""),
    text: d.get("kind") === "phone" ? null : ((d.get("text") as string | null | undefined) ?? null),
    photoPath: (d.get("photoPath") as string | null | undefined) ?? null,
    createdAt: (d.get("createdAt") as unknown) ?? null,
  }));
  // The item photo is part of the case too (Phase 10, BLM-T-0100).
  const photoPath: unknown = request.get("item.imagePath");
  if (typeof photoPath === "string") {
    messages.push({
      id: "item",
      senderId: String(request.get("customerId") ?? ""),
      kind: "item",
      text: (request.get("item.name") as string | null | undefined) ?? null,
      photoPath,
      createdAt: (request.get("createdAt") as unknown) ?? null,
    });
  }
  return messages;
}
