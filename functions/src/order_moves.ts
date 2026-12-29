/**
 * The order state machine, pure part (SPEC 13, docs/order-state-machine.md,
 * owner approved 22 Dec 2026, BLM-D-0017). No Firestore here.
 *
 * ORDER_MOVES is the move table of the document, row by row. The tests read
 * the document and compare it with this table, so change both together.
 */
export const ORDER_STATUSES = [
  "quote_accepted",
  "traveler_accepted",
  "shopping",
  "item_purchased",
  "ready_for_handover",
  "delivered",
  "customer_confirmed",
  "disputed",
  "completed",
  "cancelled",
  "expired",
] as const;
export type OrderStatus = (typeof ORDER_STATUSES)[number];

export const BEFORE_PURCHASE: readonly OrderStatus[] = ["quote_accepted", "traveler_accepted", "shopping"];
export const AFTER_PURCHASE: readonly OrderStatus[] = ["item_purchased", "ready_for_handover"];
export const HANDED_OVER: readonly OrderStatus[] = ["delivered", "customer_confirmed"];
export const FINAL_ORDER_STATUSES: readonly OrderStatus[] = ["completed", "cancelled", "expired"];

export const isFinalOrder = (status: unknown): boolean =>
  (FINAL_ORDER_STATUSES as readonly unknown[]).includes(status);

export type OrderActor = "customer" | "traveler" | "system" | "admin";
export type OrderTrigger =
  | "acceptOffer"
  | "advanceOrder"
  | "submitDeliveryCode"
  | "confirmReceipt"
  | "cancelOrder"
  | "openDispute"
  | "withdrawDispute"
  | "resolveDispute"
  | "job"
  | "systemEvent"
  | "adminCancel";

export interface OrderMove {
  id: string;
  from: readonly (OrderStatus | "new")[];
  /** "previous" = the status before the hold. */
  to: readonly (OrderStatus | "previous")[];
  who: readonly OrderActor[];
  trigger: OrderTrigger;
  /** From these statuses the move is refused once the deadline passed. */
  notLateFrom?: readonly OrderStatus[];
}

export const ORDER_MOVES: readonly OrderMove[] = [
  { id: "M1", from: ["new"], to: ["quote_accepted"], who: ["customer"], trigger: "acceptOffer" },
  { id: "M2", from: ["new"], to: ["traveler_accepted"], who: ["traveler"], trigger: "acceptOffer" },
  {
    id: "M3",
    from: ["quote_accepted"],
    to: ["traveler_accepted"],
    who: ["traveler"],
    trigger: "advanceOrder",
    notLateFrom: ["quote_accepted"],
  },
  {
    id: "M4",
    from: ["traveler_accepted"],
    to: ["shopping"],
    who: ["traveler"],
    trigger: "advanceOrder",
    notLateFrom: ["traveler_accepted"],
  },
  { id: "M5", from: ["traveler_accepted", "shopping"], to: ["item_purchased"], who: ["traveler"], trigger: "advanceOrder" },
  { id: "M6", from: ["item_purchased"], to: ["ready_for_handover"], who: ["traveler"], trigger: "advanceOrder" },
  { id: "M7", from: ["ready_for_handover"], to: ["delivered"], who: ["traveler"], trigger: "submitDeliveryCode" },
  {
    id: "M8",
    from: ["item_purchased", "ready_for_handover"],
    to: ["customer_confirmed"],
    who: ["customer"],
    trigger: "confirmReceipt",
  },
  { id: "M9", from: ["delivered"], to: ["customer_confirmed"], who: ["customer"], trigger: "confirmReceipt" },
  { id: "M10", from: ["delivered", "customer_confirmed"], to: ["completed"], who: ["system"], trigger: "job" },
  {
    id: "M11",
    from: ["quote_accepted", "traveler_accepted", "shopping"],
    to: ["cancelled"],
    who: ["customer", "traveler"],
    trigger: "cancelOrder",
  },
  { id: "M12", from: ["quote_accepted"], to: ["expired"], who: ["system"], trigger: "job" },
  { id: "M13", from: ["traveler_accepted", "shopping"], to: ["expired"], who: ["system"], trigger: "job" },
  { id: "M14", from: ["item_purchased", "ready_for_handover"], to: ["disputed"], who: ["system"], trigger: "job" },
  {
    id: "M15",
    from: ["item_purchased", "ready_for_handover", "delivered", "customer_confirmed"],
    to: ["disputed"],
    who: ["customer", "traveler"],
    trigger: "openDispute",
    notLateFrom: ["delivered", "customer_confirmed"],
  },
  { id: "M16", from: ["disputed"], to: ["previous"], who: ["customer", "traveler"], trigger: "withdrawDispute" },
  { id: "M17", from: ["disputed"], to: ["customer_confirmed"], who: ["customer"], trigger: "confirmReceipt" },
  { id: "M18", from: ["disputed"], to: ["completed", "cancelled"], who: ["admin"], trigger: "resolveDispute" },
  {
    id: "M19",
    from: ["quote_accepted", "traveler_accepted", "shopping"],
    to: ["cancelled"],
    who: ["system"],
    trigger: "systemEvent",
  },
  { id: "M20", from: ["item_purchased", "ready_for_handover"], to: ["disputed"], who: ["system"], trigger: "systemEvent" },
  {
    id: "M21",
    from: ["item_purchased", "ready_for_handover", "disputed"],
    to: ["cancelled"],
    who: ["system"],
    trigger: "systemEvent",
  },
  // Phase 9 (D3). The event shows "system" and the neutral reason "closed".
  {
    id: "M22",
    from: ["quote_accepted", "traveler_accepted", "shopping"],
    to: ["cancelled"],
    who: ["admin"],
    trigger: "adminCancel",
  },
];

/** The move for this step, or null when the table does not allow it. */
export function findMove(
  trigger: OrderTrigger,
  from: OrderStatus,
  who: OrderActor,
  to?: OrderStatus,
): OrderMove | null {
  return (
    ORDER_MOVES.find(
      (m) =>
        m.trigger === trigger &&
        m.from.includes(from) &&
        m.who.includes(who) &&
        (to === undefined || m.to.includes(to)),
    ) ?? null
  );
}

// -------------------------------------------------------- system events

export type SystemEvent = "trip" | "block" | "suspension" | "deletion";

export interface SystemOutcome {
  /** The move, or null when the status stays. */
  to: OrderStatus | null;
  /** Chat read-only, shared numbers and meeting point deleted. */
  close: boolean;
}

/** The "System events" table. Never throws: "stay" is a normal answer. */
export function systemOutcome(event: SystemEvent, status: OrderStatus): SystemOutcome {
  if (isFinalOrder(status)) return { to: null, close: false };
  if (BEFORE_PURCHASE.includes(status)) return { to: "cancelled", close: true };
  if (event === "trip") return { to: null, close: false };
  if (HANDED_OVER.includes(status)) return { to: null, close: true };
  if (event === "deletion") return { to: "cancelled", close: true };
  return { to: AFTER_PURCHASE.includes(status) ? "disputed" : null, close: true };
}

// ------------------------------------------------------------ deadlines

const HOUR_MS = 60 * 60 * 1000;

/** Owner decision D1 (22 Dec 2026), a business rule. */
export const ORDER_TIMES = {
  confirmHours: 12,
  confirmMinHours: 2,
  purchaseAfterReturnHours: 12,
  handoverHours: 72,
  problemWindowHours: 24,
  /** After a hold ends, the next deadline is at least this far away. */
  afterHoldHours: 24,
  /** Shopping and "bought" are possible from this long before departure. */
  startBeforeDepartureHours: 1,
  codeMinutes: 10,
} as const;

export interface DeadlineInput {
  tripReturnAt: Date;
  /** The move happens now. */
  now: Date;
  purchasedAt?: Date | null;
  deliveredAt?: Date | null;
  /** The move ends a hold (M16, M17). */
  afterHold?: boolean;
  /** Where the order is now and its deadline, when it is not on hold. */
  from?: OrderStatus;
  currentDeadline?: Date | null;
}

/** Statuses that share one deadline: moving inside a group never shortens it. */
const DEADLINE_GROUPS: readonly (readonly OrderStatus[])[] = [
  ["traveler_accepted", "shopping"],
  AFTER_PURCHASE,
  HANDED_OVER,
];

/** `deadlineAt` for an order that enters `status`, or null for none. */
export function deadlineFor(status: OrderStatus, input: DeadlineInput): Date | null {
  const { now, tripReturnAt } = input;
  const T = ORDER_TIMES;
  let at: number;
  switch (status) {
    case "quote_accepted":
      at = Math.max(
        Math.min(now.getTime() + T.confirmHours * HOUR_MS, tripReturnAt.getTime()),
        now.getTime() + T.confirmMinHours * HOUR_MS,
      );
      break;
    case "traveler_accepted":
    case "shopping":
      at = tripReturnAt.getTime() + T.purchaseAfterReturnHours * HOUR_MS;
      break;
    case "item_purchased":
    case "ready_for_handover":
      at = Math.max(tripReturnAt.getTime(), (input.purchasedAt ?? now).getTime()) + T.handoverHours * HOUR_MS;
      break;
    case "delivered":
    case "customer_confirmed":
      at = (input.deliveredAt ?? now).getTime() + T.problemWindowHours * HOUR_MS;
      break;
    default:
      return null;
  }
  if (input.afterHold) at = Math.max(at, now.getTime() + T.afterHoldHours * HOUR_MS);
  // A hold can have given more time than the plain rule: keep it.
  const { from, currentDeadline } = input;
  if (from && currentDeadline && DEADLINE_GROUPS.some((g) => g.includes(from) && g.includes(status))) {
    at = Math.max(at, currentDeadline.getTime());
  }
  return new Date(at);
}

/** What the job does when the deadline passed. */
export function deadlineMove(status: OrderStatus): OrderStatus | null {
  if (BEFORE_PURCHASE.includes(status)) return "expired";
  if (AFTER_PURCHASE.includes(status)) return "disputed";
  if (HANDED_OVER.includes(status)) return "completed";
  return null;
}
