/**
 * The only writer of order statuses (Phase 7, docs/order-state-machine.md,
 * ADR 0010). Every move goes through prepareMove (reads) and writeMove
 * (writes) in one transaction, so the order, the copy on the request, the
 * event, the audit entry and the side effects always change together.
 *
 * requests.ts, trips.ts, chat.ts and orders.ts use this file; it imports
 * none of them.
 */
import { DocumentData, DocumentReference, FieldValue, Timestamp, Transaction } from "firebase-admin/firestore";

import { EvidenceMessage, closeChat, conversationEvidence } from "./conversations";
import { db } from "./firebase";
import { notify, orderMoveNotifications } from "./notify";
import {
  BEFORE_PURCHASE,
  OrderActor,
  OrderStatus,
  SystemEvent,
  deadlineFor,
  isFinalOrder,
  systemOutcome,
} from "./order_moves";
import { toDate } from "./public_trip";
import { recordTrustPair } from "./trust";

export const orderRef = (orderId: string): DocumentReference => db().collection("orders").doc(orderId);
export const orderSecretsRef = (orderId: string): DocumentReference => db().collection("order_secrets").doc(orderId);
export const disputeRef = (disputeId: string): DocumentReference => db().collection("disputes").doc(disputeId);

/** The reason other people see for a hold made by the system (M14, M20). */
export const ON_HOLD = "on_hold";

export type PartyRole = "customer" | "traveler";

interface EventInput {
  from: OrderStatus | null;
  to: OrderStatus;
  byRole: OrderActor;
  actorUid: string | null;
  /** Shown to both people: always neutral for system moves. */
  reason: string | null;
  /** The real cause, for admins only (audit_log). */
  auditReason: string | null;
}

/** Event and audit entry. No codes, notes, names or addresses. */
function writeEvent(tx: Transaction, orderId: string, tripId: string, version: number, e: EventInput): void {
  // The id is the version: a duplicate move fails instead of writing twice.
  tx.create(orderRef(orderId).collection("events").doc(String(version)), {
    version,
    from: e.from,
    to: e.to,
    byRole: e.byRole,
    reason: e.reason,
    at: FieldValue.serverTimestamp(),
  });
  tx.create(db().collection("audit_log").doc(), {
    type: "order_status",
    orderId,
    requestId: orderId, // the same id: one search finds the whole story
    tripId,
    from: e.from,
    to: e.to,
    actor: e.byRole,
    actorUid: e.actorUid,
    reason: e.auditReason ?? e.reason,
    at: FieldValue.serverTimestamp(),
  });
}

/**
 * Creates the order of an agreed request (M1, M2) inside acceptOffer.
 * Writes only. The order id is the request id, so it can exist only once.
 * Returns the first status, which the caller also puts on the request, and
 * its deadline.
 */
export function createOrder(
  tx: Transaction,
  input: {
    orderId: string;
    request: DocumentData;
    agreedFeeQar: number;
    tripDepartureAt: Date | null;
    tripReturnAt: Date;
    acceptedBy: PartyRole;
    actorUid: string;
    now: Date;
  },
): { status: OrderStatus; deadlineAt: Date | null } {
  const { orderId, request, now, tripReturnAt } = input;
  const status: OrderStatus = input.acceptedBy === "customer" ? "quote_accepted" : "traveler_accepted";
  const customerId = String(request.customerId);
  const travelerId = String(request.travelerId);
  const tripId = String(request.tripId);
  const deadline = deadlineFor(status, { now, tripReturnAt });
  tx.create(orderRef(orderId), {
    requestId: orderId,
    tripId,
    customerId,
    travelerId,
    participantIds: [customerId, travelerId],
    deliveryMethod: (request.deliveryMethod as string | undefined) ?? null,
    agreedFeeQar: input.agreedFeeQar,
    status,
    version: 1,
    deadlineAt: deadline ? Timestamp.fromDate(deadline) : null,
    // For the app only ("you can start from ..."); the trip cannot change
    // while it has an order.
    tripDepartureAt: input.tripDepartureAt ? Timestamp.fromDate(input.tripDepartureAt) : null,
    tripReturnAt: Timestamp.fromDate(tripReturnAt),
    purchasedAt: null,
    deliveredAt: null,
    closeReason: null,
    meetingPoint: null,
    meetingVersion: 0,
    dispute: null,
    disputeCounts: { customer: 0, traveler: 0 },
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  });
  writeEvent(tx, orderId, tripId, 1, {
    from: null,
    to: status,
    byRole: input.acceptedBy,
    actorUid: input.actorUid,
    reason: null,
    auditReason: null,
  });
  return { status, deadlineAt: deadline };
}

export interface MoveInput {
  to: OrderStatus;
  byRole: OrderActor;
  actorUid: string | null;
  now: Date;
  reason?: string | null;
  auditReason?: string | null;
  /** closeReason of the order and the request, for a final status. */
  closeReason?: string;
  /** Only for a person's own problem report (M15). */
  disputeNote?: string | null;
  /** Result of the problem record when the order leaves `disputed`. */
  resolution?: string;
  /** The move ends a hold (M16, M17). */
  afterHold?: boolean;
  /** Chat read-only, numbers and meeting point deleted, whatever the move. */
  close?: boolean;
  /** M21: the problem record stays open for the admin. */
  keepDisputeOpen?: boolean;
  /** Extra fields for the request (account deletion scrubs names). */
  requestExtra?: DocumentData;
  /** This person did it themselves (cancelled their trip): no entry. */
  silentFor?: PartyRole;
}

export interface PreparedMove {
  order: DocumentData;
  input: MoveInput;
  tripRef: DocumentReference | null;
  profiles: DocumentReference[];
  evidence: EvidenceMessage[] | null;
}

/** Every read a move needs. Call before the first write. */
export async function prepareMove(
  tx: Transaction,
  orderId: string,
  order: DocumentData,
  input: MoveInput,
): Promise<PreparedMove> {
  const firestore = db();
  let tripRef: DocumentReference | null = null;
  const profiles: DocumentReference[] = [];
  let evidence: EvidenceMessage[] | null = null;
  if (input.to === "cancelled" || input.to === "expired") {
    const ref = firestore.collection("trips").doc(String(order.tripId));
    if ((await tx.get(ref)).exists) tripRef = ref;
  }
  if (input.to === "completed") {
    const refs = [order.customerId, order.travelerId].map((id) => firestore.collection("users").doc(String(id)));
    for (const snap of await Promise.all(refs.map((r) => tx.get(r)))) {
      if (snap.exists) profiles.push(snap.ref);
    }
  }
  if (input.to === "disputed" || input.keepDisputeOpen) {
    const secrets = await tx.get(orderSecretsRef(orderId));
    const saved: unknown = secrets.get("savedEvidence");
    // After an account deletion the messages are scrubbed: use the copy.
    evidence = Array.isArray(saved) ? (saved as EvidenceMessage[]) : await conversationEvidence(orderId);
  }
  return { order, input, tripRef, profiles, evidence };
}

/** Writes a move and all its side effects. Writes only. */
export function writeMove(tx: Transaction, orderId: string, prepared: PreparedMove): OrderStatus {
  const { order, input } = prepared;
  const { to, now } = input;
  const from = order.status as OrderStatus;
  const version = Number(order.version) + 1;
  const final = isFinalOrder(to);
  const reason = input.reason ?? null;
  const nowTs = Timestamp.fromDate(now);

  const purchasedAt: unknown = to === "item_purchased" && !order.purchasedAt ? nowTs : ((order.purchasedAt as unknown) ?? null);
  const handedOver = to === "delivered" || to === "customer_confirmed";
  const deliveredAt: unknown = handedOver && !order.deliveredAt ? nowTs : ((order.deliveredAt as unknown) ?? null);
  const deadline = deadlineFor(to, {
    now,
    tripReturnAt: toDate(order.tripReturnAt) ?? now,
    purchasedAt: toDate(purchasedAt),
    deliveredAt: toDate(deliveredAt),
    afterHold: input.afterHold,
    from,
    currentDeadline: toDate(order.deadlineAt),
  });

  const update: DocumentData = {
    status: to,
    version,
    purchasedAt,
    deliveredAt,
    deadlineAt: deadline ? Timestamp.fromDate(deadline) : null,
    updatedAt: FieldValue.serverTimestamp(),
  };
  if (final) {
    update.closeReason = input.closeReason ?? null;
    update.closedAt = nowTs;
  }
  if (final || handedOver || to === "disputed" || input.close) update.meetingPoint = null;

  // ---- problem record
  const current = order.dispute as DocumentData | null | undefined;
  if (from === "disputed" && current && !input.keepDisputeOpen) {
    tx.set(
      disputeRef(String(current.id)),
      { status: "resolved", resolution: input.resolution ?? to, resolvedAt: nowTs, updatedAt: FieldValue.serverTimestamp() },
      { merge: true },
    );
    update.dispute = null;
  }
  const needsRecord = to === "disputed" || (input.keepDisputeOpen === true && !current);
  if (needsRecord) {
    const id = `${orderId}_${version}`;
    const byParty = input.byRole === "customer" || input.byRole === "traveler";
    const disputeReason = to === "disputed" ? (reason ?? ON_HOLD) : "account_deleted";
    update.dispute = {
      id,
      byRole: input.byRole,
      reason: disputeReason,
      fromStatus: from,
      openedAt: nowTs,
      statements: { customer: input.byRole === "customer", traveler: input.byRole === "traveler" },
    };
    if (byParty) update[`disputeCounts.${input.byRole}`] = FieldValue.increment(1);
    tx.create(disputeRef(id), {
      orderId,
      customerId: String(order.customerId),
      travelerId: String(order.travelerId),
      openedBy: byParty ? input.actorUid : null,
      byRole: input.byRole,
      reason: disputeReason,
      note: input.disputeNote ?? null,
      status: "open",
      resolution: null,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.create(disputeRef(id).collection("private").doc("evidence"), { messages: prepared.evidence ?? [] });
  } else if (input.keepDisputeOpen && current) {
    // A problem was already open: keep the newest chat text too.
    tx.set(disputeRef(String(current.id)).collection("private").doc("evidence_at_deletion"), {
      messages: prepared.evidence ?? [],
    });
  }

  tx.update(orderRef(orderId), update);

  // ---- delivery code: the counts stay until the order ends
  if (final) {
    tx.delete(orderSecretsRef(orderId));
  } else if (from === "ready_for_handover") {
    tx.set(orderSecretsRef(orderId), { codeHash: null, expiresAt: null, wrongTries: 0 }, { merge: true });
  }

  // ---- copy on the request (the Orders list sorts by updatedAt)
  tx.update(db().collection("trip_requests").doc(orderId), {
    orderStatus: to,
    ...(final ? { endedAt: nowTs } : {}),
    ...(to === "cancelled" || to === "expired"
      ? { status: "cancelled", closeReason: input.closeReason ?? null, closedAt: FieldValue.serverTimestamp() }
      : {}),
    ...(input.requestExtra ?? {}),
    updatedAt: FieldValue.serverTimestamp(),
  });

  writeEvent(tx, orderId, String(order.tripId), version, {
    from,
    to,
    byRole: input.byRole,
    actorUid: input.actorUid,
    reason,
    auditReason: input.auditReason ?? null,
  });

  if (prepared.tripRef) {
    tx.update(prepared.tripRef, {
      acceptedRequests: FieldValue.increment(-1),
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
  for (const profile of prepared.profiles) tx.update(profile, { completedOrders: FieldValue.increment(1) });
  // Phase 8: a delivery to this customer counts for the trusted badge, only
  // when both people still have an account.
  if (to === "completed" && prepared.profiles.length === 2) {
    recordTrustPair(tx, String(order.travelerId), String(order.customerId));
  }
  if (final || input.close) closeChat(tx, orderId, order);

  // ---- notifications (ADR 0012): the version makes the id
  const actorRole =
    input.actorUid === null ? null : input.actorUid === order.customerId ? "customer" : input.actorUid === order.travelerId ? "traveler" : null;
  for (const n of orderMoveNotifications({ from, to, byRole: input.byRole, actorRole, withdrawn: input.resolution === "withdrawn" })) {
    if (input.silentFor === n.role) continue;
    // Nobody left to review.
    if (n.type === "leave_review" && prepared.profiles.length < 2) continue;
    notify(tx, {
      id: `order_${orderId}_${version}_${n.role}_${n.type}`,
      uid: String(n.role === "customer" ? order.customerId : order.travelerId),
      type: n.type,
      params: { requestId: orderId },
    });
  }
  return to;
}

export interface SystemEventInput {
  event: SystemEvent;
  now: Date;
  actorUid: string | null;
  /** Extra fields for the request (account deletion scrubs names). */
  requestExtra?: DocumentData;
  /**
   * The trip was not ended by its traveler (suspension, removed by an
   * admin): both people see "closed", and this cause goes to audit_log.
   */
  hiddenCause?: string | null;
}

/** The neutral reason. */
export const CLOSED = "closed";
/** Shown to both people. Block and suspension look the same (plan D3). */
export const SYSTEM_CLOSE_REASON: Record<SystemEvent, string> = {
  trip: "trip_cancelled",
  block: "closed",
  suspension: "closed",
  deletion: "account_deleted",
};
/** The real cause, for admins only (audit_log). */
const SYSTEM_AUDIT_REASON: Record<SystemEvent, string> = {
  trip: "trip_cancelled",
  block: "blocked",
  suspension: "suspended",
  deletion: "account_deleted",
};

/**
 * One row of the "System events" table for one order, inside a
 * transaction that already read the order. Returns the new status, or null
 * when the status stays. Never throws for a status it does not move.
 */
export async function applySystemEvent(
  tx: Transaction,
  orderId: string,
  order: DocumentData,
  input: SystemEventInput,
): Promise<OrderStatus | null> {
  const status = order.status as OrderStatus;
  const outcome = systemOutcome(input.event, status);
  const requestDoc = db().collection("trip_requests").doc(orderId);
  if (outcome.to === null) {
    if (outcome.close) {
      let evidence: EvidenceMessage[] | null = null;
      if (input.event === "deletion") {
        // Only once: when a failed deletion runs again, the messages are
        // already scrubbed and must not replace the good copy.
        const saved: unknown = (await tx.get(orderSecretsRef(orderId))).get("savedEvidence");
        if (!Array.isArray(saved)) evidence = await conversationEvidence(orderId);
      }
      tx.update(orderRef(orderId), { meetingPoint: null, updatedAt: FieldValue.serverTimestamp() });
      closeChat(tx, orderId, order);
      // Kept until the order ends, in case a problem is reported (M15).
      if (evidence) tx.set(orderSecretsRef(orderId), { savedEvidence: evidence }, { merge: true });
    }
    if (input.requestExtra) tx.update(requestDoc, input.requestExtra);
    return null;
  }
  const shown = input.hiddenCause ? CLOSED : SYSTEM_CLOSE_REASON[input.event];
  const deletionAfterPurchase = input.event === "deletion" && outcome.to === "cancelled" && !BEFORE_PURCHASE.includes(status);
  const prepared = await prepareMove(tx, orderId, order, {
    to: outcome.to,
    byRole: "system",
    actorUid: input.actorUid,
    now: input.now,
    reason: outcome.to === "disputed" ? ON_HOLD : shown,
    auditReason: input.hiddenCause ?? SYSTEM_AUDIT_REASON[input.event],
    closeReason: shown,
    close: outcome.close,
    keepDisputeOpen: deletionAfterPurchase,
    requestExtra: input.requestExtra,
    silentFor: input.event === "trip" ? "traveler" : undefined,
  });
  return writeMove(tx, orderId, prepared);
}
