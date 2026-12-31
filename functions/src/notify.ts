/**
 * The notification list (Phase 8, SPEC 18, ADR 0012). A leaf file: every
 * place that changes something calls notify() in the same transaction, so
 * the change and its notification always happen together. The push is sent
 * later by a trigger (push.ts).
 *
 * The id comes from the thing that happened (order version, offer id, ...),
 * so a repeat never makes a second entry. `params` holds ids and times only:
 * no names, items, notes, addresses, numbers or causes. The app reads names
 * from the request, so nothing personal stays in another person's list.
 */
import { DocumentData, FieldValue, Transaction } from "firebase-admin/firestore";

import { db } from "./firebase";
import type { OrderStatus } from "./order_moves";

export const NOTIFICATION_GROUPS = ["orders", "messages", "reviews", "tripAlerts"] as const;
export type NotificationGroup = (typeof NOTIFICATION_GROUPS)[number];

/** Every kind of entry and the switch it belongs to. */
export const NOTIFICATION_TYPES = {
  new_request: "orders",
  new_offer: "orders",
  offer_accepted: "orders",
  confirm_order: "orders",
  request_rejected: "orders",
  request_closed: "orders",
  request_expired: "orders",
  order_confirmed: "orders",
  item_purchased: "orders",
  traveler_arriving: "orders",
  delivered: "orders",
  customer_confirmed: "orders",
  order_expired: "orders",
  order_on_hold: "orders",
  problem_opened: "orders",
  problem_update: "orders",
  meeting_suggested: "orders",
  meeting_agreed: "orders",
  trip_starting: "orders",
  offer_reminder: "orders",
  order_reminder: "orders",
  leave_review: "reviews",
  new_review: "reviews",
  friend_joined: "reviews",
  trip_alert: "tripAlerts",
  // Phase 9.
  trip_removed: "orders",
  support_reply: "messages",
  identity_result: "messages",
} as const satisfies Record<string, NotificationGroup>;
export type NotificationType = keyof typeof NOTIFICATION_TYPES;

/** Ids and times only. */
export interface NotificationParams {
  requestId?: string;
  tripId?: string;
  supportId?: string;
  /** Milliseconds. */
  deadlineAt?: number;
}

export interface NotificationInput {
  /** Fixed id of the event. */
  id: string;
  uid: string;
  type: NotificationType;
  params: NotificationParams;
}

export const notificationRef = (id: string): FirebaseFirestore.DocumentReference =>
  db().collection("notifications").doc(id);

export function notificationData(input: Omit<NotificationInput, "id">): DocumentData {
  return {
    uid: input.uid,
    type: input.type,
    group: NOTIFICATION_TYPES[input.type],
    params: input.params,
    readAt: null,
    createdAt: FieldValue.serverTimestamp(),
  };
}

/**
 * Adds an entry inside a transaction. Writes only. `set`, not `create`: a
 * repeat must never make the change itself (an order move) fail.
 */
export function notify(tx: Transaction, input: NotificationInput): void {
  tx.set(notificationRef(input.id), notificationData(input));
}

/**
 * Adds an entry outside a transaction (jobs). False when it exists. A job
 * asks for the same entry every 15 minutes: the look first is cheaper than a
 * refused write (Phase 10, docs/performance.md).
 */
export async function notifyOnce(input: NotificationInput): Promise<boolean> {
  if ((await notificationRef(input.id).get()).exists) return false;
  try {
    await notificationRef(input.id).create(notificationData(input));
    return true;
  } catch (error) {
    if ((error as { code?: unknown }).code === 6) return false; // ALREADY_EXISTS
    throw error;
  }
}

// ---------------------------------------------------------- order moves

type Party = "customer" | "traveler";
const OTHER: Record<Party, Party> = { customer: "traveler", traveler: "customer" };

export interface OrderMoveInfo {
  from: OrderStatus;
  to: OrderStatus;
  byRole: Party | "system" | "admin";
  /** The person who caused a system move (block): gets no entry. */
  actorRole: Party | null;
  /** The person took their problem back (M16). */
  withdrawn?: boolean;
}

/** Who hears about an order move, and what. Pure; the table is in ADR 0012. */
export function orderMoveNotifications(m: OrderMoveInfo): { role: Party; type: NotificationType }[] {
  const both = (type: NotificationType): { role: Party; type: NotificationType }[] =>
    (["customer", "traveler"] as const).filter((r) => r !== m.actorRole).map((role) => ({ role, type }));
  const party = m.byRole === "customer" || m.byRole === "traveler" ? m.byRole : null;
  const other = (type: NotificationType): { role: Party; type: NotificationType }[] =>
    party ? [{ role: OTHER[party], type }] : both(type);

  // First: M16 returns to the status before the problem, whatever it was.
  if (m.withdrawn) return other("problem_update");
  if (m.to === "completed") {
    return [...(m.byRole === "admin" ? both("problem_update") : []), ...both("leave_review")];
  }
  if (m.to === "disputed") return party ? other("problem_opened") : both("order_on_hold");
  if (m.to === "cancelled") return m.byRole === "admin" ? both("problem_update") : other("request_closed");
  if (m.to === "expired") return both("order_expired");
  if (m.to === "customer_confirmed") return [{ role: "traveler", type: "customer_confirmed" }];
  switch (m.to) {
    case "traveler_accepted":
      return [{ role: "customer", type: "order_confirmed" }];
    case "item_purchased":
      return [{ role: "customer", type: "item_purchased" }];
    case "ready_for_handover":
      return [{ role: "customer", type: "traveler_arriving" }];
    case "delivered":
      return [{ role: "customer", type: "delivered" }];
    default:
      return [];
  }
}
