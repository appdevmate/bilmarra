/**
 * Phase 7: orders and delivery (SPEC 13, 15, 19 meeting point;
 * docs/plans/phase-7-plan.md, docs/order-state-machine.md, ADR 0010).
 *
 * Clients never write `orders`, its events, `order_secrets` or `disputes`
 * (firestore.rules). Each callable reads the order again in a transaction,
 * asks the move table (order_moves.ts) and writes through order_writes.ts.
 *
 * Every callable that moves an order gets the status the app saw
 * (`fromStatus`; withdrawDispute and resolveDispute get the problem they saw, and
 * submitDeliveryCode needs none: the code fits only one status). A repeat of a move that already happened answers with the
 * current status and writes nothing; any other difference is
 * `order-changed`. A missing order and someone else's look the same.
 */
import {
  DocumentData,
  FieldValue,
  QueryDocumentSnapshot,
  Timestamp,
  Transaction,
} from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";

import { isAvailable, readPerson, requireActive } from "./account_status";
import { adminLog, refuseOwn, requireAdmin, requireNote } from "./admin_guard";
import { requireUid } from "./auth_guard";
import { DISPUTE_REASONS, ORDER_CANCEL_REASONS, ORDER_LIMITS } from "./config";
import { blockRef, conversationRef } from "./conversations";
import { hashDeliveryCode, newDeliveryCode, sameHash, textHasCode } from "./delivery_code";
import { errorCode } from "./errors";
import { db } from "./firebase";
import { notify } from "./notify";
import {
  AFTER_PURCHASE,
  BEFORE_PURCHASE,
  HANDED_OVER,
  ORDER_STATUSES,
  ORDER_TIMES,
  OrderMove,
  OrderStatus,
  OrderTrigger,
  deadlineMove,
  findMove,
  isFinalOrder,
} from "./order_moves";
import {
  ON_HOLD,
  MoveInput,
  PartyRole,
  disputeRef,
  orderRef,
  orderSecretsRef,
  prepareMove,
  writeMove,
} from "./order_writes";
import { toDate } from "./public_trip";
import { enforceRateLimit } from "./rate_limit";
import { countSafety } from "./signals";
import { hasContactOrLink, toWesternDigits } from "./validation";

const HOUR_MS = 60 * 60 * 1000;
const ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;

function invalid(field: string): HttpsError {
  return new HttpsError("invalid-argument", `invalid-${field}`);
}
const refused = (message: string): HttpsError => new HttpsError("failed-precondition", message);
const orderChanged = (): HttpsError => new HttpsError("aborted", "order-changed");

function input(request: CallableRequest<unknown>, keys: readonly string[]): Record<string, unknown> {
  const data = request.data;
  if (typeof data !== "object" || data === null || Array.isArray(data)) throw invalid("input");
  for (const key of Object.keys(data)) if (!keys.includes(key)) throw invalid(key);
  return data as Record<string, unknown>;
}

function parseOrderId(data: Record<string, unknown>): string {
  if (typeof data.orderId !== "string" || !ID_PATTERN.test(data.orderId)) throw invalid("orderId");
  return data.orderId;
}

/** The problem the person saw: an old screen never touches a newer one. */
function parseDisputeId(data: Record<string, unknown>): string {
  if (typeof data.disputeId !== "string" || !ID_PATTERN.test(data.disputeId)) throw invalid("disputeId");
  return data.disputeId;
}

function parseStatus(value: unknown, field: string): OrderStatus {
  if (typeof value !== "string" || !(ORDER_STATUSES as readonly string[]).includes(value)) throw invalid(field);
  return value as OrderStatus;
}

function parseOneOf<T extends string>(value: unknown, allowed: readonly T[], field: string): T {
  if (typeof value !== "string" || !(allowed as readonly string[]).includes(value)) throw invalid(field);
  return value as T;
}

function parseText(value: unknown, field: string, max: number): string | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== "string") throw invalid(field);
  const text = value.trim().replace(/[ \t]+/g, " ");
  if (text.length > max) throw invalid(field);
  if (hasContactOrLink(text)) throw new HttpsError("invalid-argument", "contact-info");
  return text.length === 0 ? null : text;
}

interface OrderContext {
  uid: string;
  order: DocumentData;
  status: OrderStatus;
  role: PartyRole;
  otherId: string;
}

function roleIn(order: DocumentData, uid: string): PartyRole | null {
  if (order.customerId === uid) return "customer";
  if (order.travelerId === uid) return "traveler";
  return null;
}

/**
 * Reads the order and the caller's profile (must be active; a suspended
 * person can only add their side to a problem, Phase 9 decision D4).
 */
async function readAsParty(
  tx: Transaction,
  uid: string,
  orderId: string,
  options: { suspendedToo?: boolean } = {},
): Promise<OrderContext> {
  const [snap, profile] = await Promise.all([
    tx.get(orderRef(orderId)),
    readPerson(tx, uid),
  ]);
  requireActive(options.suspendedToo ? { ...profile, suspended: false } : profile);
  const order = snap.data();
  const role = order ? roleIn(order, uid) : null;
  if (!order || !role) throw new HttpsError("not-found", "order-not-found");
  return {
    uid,
    order,
    status: order.status as OrderStatus,
    role,
    otherId: String(role === "customer" ? order.travelerId : order.customerId),
  };
}

function isLate(order: DocumentData, now: Date): boolean {
  const deadline = toDate(order.deadlineAt);
  return deadline !== null && deadline.getTime() <= now.getTime();
}

/** The table row for this step, or an error. */
function requireMove(ctx: OrderContext, trigger: OrderTrigger, now: Date, to?: OrderStatus): OrderMove {
  const move = findMove(trigger, ctx.status, ctx.role, to);
  if (!move) throw refused("move-not-allowed");
  if (move.notLateFrom?.includes(ctx.status) && isLate(ctx.order, now)) throw refused("order-late");
  return move;
}

async function move(tx: Transaction, orderId: string, ctx: OrderContext, m: MoveInput): Promise<OrderStatus> {
  return writeMove(tx, orderId, await prepareMove(tx, orderId, ctx.order, m));
}

// --------------------------------------------------------- traveler steps

/** advanceOrder: M3 (I'll bring it), M4 (shopping), M5 (bought), M6 (here). */
export async function advanceOrderHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: OrderStatus }> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "fromStatus", "toStatus"]);
  const orderId = parseOrderId(data);
  const from = parseStatus(data.fromStatus, "fromStatus");
  const to = parseStatus(data.toStatus, "toStatus");
  await enforceRateLimit(uid, "advanceOrder", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId);
    if (ctx.role !== "traveler") throw new HttpsError("permission-denied", "traveler-only");
    if (!findMove("advanceOrder", from, "traveler", to)) throw refused("move-not-allowed");
    if (ctx.status === to) return { status: to };
    if (ctx.status !== from) throw orderChanged();
    requireMove(ctx, "advanceOrder", now, to);
    if (to !== "ready_for_handover") {
      // Reading the trip here makes a trip cancel at the same moment wait
      // for this move, or this move see the cancelled trip.
      const trip = (await tx.get(db().collection("trips").doc(String(ctx.order.tripId)))).data();
      if (!trip || trip.status === "cancelled") throw refused("trip-closed");
      const departure = toDate(trip.departureAt);
      const earliest = departure
        ? departure.getTime() - ORDER_TIMES.startBeforeDepartureHours * HOUR_MS
        : Number.NEGATIVE_INFINITY;
      if (to !== "traveler_accepted" && now.getTime() < earliest) throw refused("trip-not-started");
    }
    return { status: await move(tx, orderId, ctx, { to, byRole: "traveler", actorUid: uid, now }) };
  });
}

/** cancelOrder: M11, either person, before the item is bought (D2). */
export async function cancelOrderHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: OrderStatus }> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "fromStatus", "reason"]);
  const orderId = parseOrderId(data);
  const from = parseStatus(data.fromStatus, "fromStatus");
  const reason = parseOneOf(data.reason, ORDER_CANCEL_REASONS, "reason");
  await enforceRateLimit(uid, "cancelOrder", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId);
    if (ctx.status === "cancelled" && ctx.order.closeReason === `by_${ctx.role}`) return { status: ctx.status };
    if (ctx.status !== from) throw orderChanged();
    requireMove(ctx, "cancelOrder", now);
    const status = await move(tx, orderId, ctx, {
      to: "cancelled",
      byRole: ctx.role,
      actorUid: uid,
      now,
      reason,
      closeReason: `by_${ctx.role}`,
    });
    return { status };
  });
}

// --------------------------------------------------------- meeting point

/** The live code hash of an order that is ready, or null. */
async function liveCodeHash(tx: Transaction, orderId: string, order: DocumentData, now: Date): Promise<string | null> {
  if (order.status !== "ready_for_handover") return null;
  const secrets = await tx.get(orderSecretsRef(orderId));
  const hash: unknown = secrets.get("codeHash");
  const expiresAt = toDate(secrets.get("expiresAt"));
  return typeof hash === "string" && expiresAt && expiresAt.getTime() > now.getTime() ? hash : null;
}

/**
 * Refuses the CUSTOMER's own text when it contains the live delivery code.
 * Never call it for the traveler (it would confirm a guess).
 */
export async function refuseCodeInCustomerText(
  tx: Transaction,
  orderId: string,
  order: DocumentData | undefined,
  text: string | null,
  now: Date,
): Promise<void> {
  if (!order || text === null) return;
  const hash = await liveCodeHash(tx, orderId, order, now);
  if (hash && textHasCode(orderId, text, hash)) throw new HttpsError("invalid-argument", "code-in-text");
}

function requireMeetingOpen(ctx: OrderContext, chatState: unknown, blocked: boolean): void {
  if (!BEFORE_PURCHASE.includes(ctx.status) && !AFTER_PURCHASE.includes(ctx.status)) {
    throw refused("meeting-closed");
  }
  if (chatState !== "open" || blocked) throw refused("meeting-closed");
}

async function readBlocked(tx: Transaction, uid: string, otherId: string): Promise<boolean> {
  const [a, b] = await Promise.all([tx.get(blockRef(uid, otherId)), tx.get(blockRef(otherId, uid))]);
  return a.exists || b.exists;
}

/**
 * setMeetingPoint: suggests a listed public place, or (only the customer of
 * a "deliver to me" order, only after the item is bought) a typed address.
 * No GPS. The other person's "Agree" starts again after each change.
 */
export async function setMeetingPointHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ version: number }> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "type", "placeId", "address", "note", "meetAt"]);
  const orderId = parseOrderId(data);
  const type = parseOneOf(data.type, ["place", "address"] as const, "type");
  const note = parseText(data.note, "note", ORDER_LIMITS.meetingNoteMax);
  let meetAt: Date | null = null;
  if (data.meetAt !== undefined && data.meetAt !== null) {
    if (typeof data.meetAt !== "number" || !Number.isInteger(data.meetAt)) throw invalid("meetAt");
    meetAt = new Date(data.meetAt);
    const max = now.getTime() + ORDER_LIMITS.meetAtMaxDays * 24 * HOUR_MS;
    if (!(meetAt.getTime() >= now.getTime() - 5 * 60_000 && meetAt.getTime() <= max)) throw invalid("meetAt");
  }
  let placeId: string | null = null;
  let address: string | null = null;
  if (type === "place") {
    if (typeof data.placeId !== "string" || !ID_PATTERN.test(data.placeId)) throw invalid("placeId");
    if (data.address !== undefined && data.address !== null) throw invalid("address");
    placeId = data.placeId;
  } else {
    if (data.placeId !== undefined && data.placeId !== null) throw invalid("placeId");
    address = parseText(data.address, "address", ORDER_LIMITS.addressMax);
    if (address === null || address.length < ORDER_LIMITS.addressMin) throw invalid("address");
  }
  await enforceRateLimit(uid, "setMeetingPoint", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId);
    const [chat, blocked, place] = await Promise.all([
      tx.get(conversationRef(orderId)),
      readBlocked(tx, uid, ctx.otherId),
      placeId ? tx.get(db().collection("places").doc(placeId)) : Promise.resolve(null),
    ]);
    requireMeetingOpen(ctx, chat.get("state"), blocked);
    if (type === "address") {
      if (ctx.role !== "customer" || ctx.order.deliveryMethod !== "deliverToCustomer") {
        throw refused("address-not-allowed");
      }
      if (!AFTER_PURCHASE.includes(ctx.status)) throw refused("address-too-early");
    }
    if (place && !place.exists) throw new HttpsError("not-found", "place-not-found");
    if (ctx.role === "customer") {
      await refuseCodeInCustomerText(tx, orderId, ctx.order, [address, note].filter(Boolean).join(" | ") || null, now);
    }
    const version = Number(ctx.order.meetingVersion ?? 0) + 1;
    tx.update(orderRef(orderId), {
      meetingPoint: {
        type,
        placeId,
        placeName: (place?.get("name") as DocumentData | undefined) ?? null,
        areaName: (place?.get("areaName") as DocumentData | undefined) ?? null,
        address,
        note,
        meetAt: meetAt ? Timestamp.fromDate(meetAt) : null,
        byRole: ctx.role,
        agreed: false,
        version,
      },
      meetingVersion: version,
      updatedAt: FieldValue.serverTimestamp(),
    });
    notify(tx, {
      id: `meet_${orderId}_${version}`,
      uid: ctx.otherId,
      type: "meeting_suggested",
      params: { requestId: orderId },
    });
    return { version };
  });
}

/** agreeMeetingPoint: the other person agrees to the version they saw. */
export async function agreeMeetingPointHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ agreed: true }> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "version"]);
  const orderId = parseOrderId(data);
  if (typeof data.version !== "number" || !Number.isInteger(data.version)) throw invalid("version");
  const version = data.version;
  await enforceRateLimit(uid, "agreeMeetingPoint", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId);
    const [chat, blocked] = await Promise.all([tx.get(conversationRef(orderId)), readBlocked(tx, uid, ctx.otherId)]);
    requireMeetingOpen(ctx, chat.get("state"), blocked);
    const point = ctx.order.meetingPoint as DocumentData | null;
    if (!point || point.version !== version) throw orderChanged();
    if (point.byRole === ctx.role) throw refused("own-meeting-point");
    if (point.agreed !== true) {
      tx.update(orderRef(orderId), { "meetingPoint.agreed": true, updatedAt: FieldValue.serverTimestamp() });
      notify(tx, {
        id: `meet_${orderId}_${version}_ok`,
        uid: ctx.otherId,
        type: "meeting_agreed",
        params: { requestId: orderId },
      });
    }
    return { agreed: true as const };
  });
}

// --------------------------------------------------------- delivery code

/**
 * createDeliveryCode: the customer asks for a code at the handover. A new
 * code replaces the old one. The plain code is in this answer only.
 */
export async function createDeliveryCodeHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ code: string; expiresAt: number }> {
  const uid = requireUid(request);
  const orderId = parseOrderId(input(request, ["orderId"]));
  await enforceRateLimit(uid, "createDeliveryCode", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId);
    if (ctx.role !== "customer") throw new HttpsError("permission-denied", "customer-only");
    if (ctx.status !== "ready_for_handover") throw refused("not-ready");
    const secrets = await tx.get(orderSecretsRef(orderId));
    if (
      Number(secrets.get("codesMade") ?? 0) >= ORDER_LIMITS.codesPerOrder ||
      Number(secrets.get("wrongTotal") ?? 0) >= ORDER_LIMITS.wrongTriesPerOrder
    ) {
      throw new HttpsError("resource-exhausted", "code-locked");
    }
    const code = newDeliveryCode();
    const expiresAt = new Date(now.getTime() + ORDER_TIMES.codeMinutes * 60_000);
    tx.set(
      orderSecretsRef(orderId),
      {
        codeHash: hashDeliveryCode(orderId, code),
        expiresAt: Timestamp.fromDate(expiresAt),
        wrongTries: 0,
        codesMade: FieldValue.increment(1),
      },
      { merge: true },
    );
    return { code, expiresAt: expiresAt.getTime() };
  });
}

export interface CodeAnswer {
  result: "delivered" | "wrong" | "expired" | "locked";
  triesLeft: number;
}

/**
 * submitDeliveryCode: M7. A wrong try is a normal answer, not an error: an
 * error inside the transaction would undo the count.
 */
export async function submitDeliveryCodeHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<CodeAnswer> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "code"]);
  const orderId = parseOrderId(data);
  const code = typeof data.code === "string" ? toWesternDigits(data.code) : "";
  if (!/^[0-9]{6}$/.test(code)) throw invalid("code");
  await enforceRateLimit(uid, "submitDeliveryCode", now);

  const answer = await db().runTransaction(async (tx): Promise<CodeAnswer> => {
    const ctx = await readAsParty(tx, uid, orderId);
    if (ctx.role !== "traveler") throw new HttpsError("permission-denied", "traveler-only");
    if (HANDED_OVER.includes(ctx.status)) return { result: "delivered", triesLeft: 0 };
    requireMove(ctx, "submitDeliveryCode", now);
    const secrets = await tx.get(orderSecretsRef(orderId));
    const wrongTotal = Number(secrets.get("wrongTotal") ?? 0);
    const wrongTries = Number(secrets.get("wrongTries") ?? 0);
    if (wrongTotal >= ORDER_LIMITS.wrongTriesPerOrder) return { result: "locked", triesLeft: 0 };
    const hash = await liveCodeHash(tx, orderId, ctx.order, now);
    if (!hash || wrongTries >= ORDER_LIMITS.codeTries) return { result: "expired", triesLeft: 0 };
    if (!sameHash(hashDeliveryCode(orderId, code), hash)) {
      const triesLeft = Math.min(
        ORDER_LIMITS.codeTries - wrongTries - 1,
        ORDER_LIMITS.wrongTriesPerOrder - wrongTotal - 1,
      );
      tx.update(orderSecretsRef(orderId), {
        wrongTries: FieldValue.increment(1),
        wrongTotal: FieldValue.increment(1),
        ...(triesLeft <= 0 ? { codeHash: null } : {}),
      });
      return { result: "wrong", triesLeft: Math.max(0, triesLeft) };
    }
    await move(tx, orderId, ctx, { to: "delivered", byRole: "traveler", actorUid: uid, now });
    return { result: "delivered", triesLeft: 0 };
  });
  if (answer.result === "wrong") await countSafety(uid, "wrongCodes", now);
  return answer;
}

/** confirmReceipt: "I got it" (M8, M9, M17). */
export async function confirmReceiptHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: OrderStatus }> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "fromStatus"]);
  const orderId = parseOrderId(data);
  const from = parseStatus(data.fromStatus, "fromStatus");
  await enforceRateLimit(uid, "confirmReceipt", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId);
    if (ctx.role !== "customer") throw new HttpsError("permission-denied", "customer-only");
    if (ctx.status === "customer_confirmed") return { status: ctx.status };
    if (ctx.status !== from) throw orderChanged();
    requireMove(ctx, "confirmReceipt", now);
    const held = ctx.status === "disputed";
    if (held) {
      const dispute = ctx.order.dispute as DocumentData | null;
      if (dispute?.byRole === "traveler" || dispute?.fromStatus === "customer_confirmed") {
        throw refused("move-not-allowed");
      }
    }
    const status = await move(tx, orderId, ctx, {
      to: "customer_confirmed",
      byRole: "customer",
      actorUid: uid,
      now,
      afterHold: held,
      resolution: "customer_confirmed",
    });
    return { status };
  });
}

// --------------------------------------------------------------- problems

/** openDispute: M15, the order goes on hold (D4). */
export async function openDisputeHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: OrderStatus }> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "fromStatus", "reason", "note"]);
  const orderId = parseOrderId(data);
  const from = parseStatus(data.fromStatus, "fromStatus");
  const reason = parseOneOf(data.reason, DISPUTE_REASONS, "reason");
  const note = parseText(data.note, "note", ORDER_LIMITS.disputeNoteMax);
  await enforceRateLimit(uid, "openDispute", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId);
    if (ctx.status === "disputed" && (ctx.order.dispute as DocumentData | null)?.byRole === ctx.role) {
      return { status: ctx.status };
    }
    if (ctx.status !== from) throw orderChanged();
    requireMove(ctx, "openDispute", now);
    const counts = (ctx.order.disputeCounts ?? {}) as Record<string, unknown>;
    if (Number(counts[ctx.role] ?? 0) >= ORDER_LIMITS.disputesPerPerson) {
      throw new HttpsError("resource-exhausted", "disputes-limit");
    }
    const status = await move(tx, orderId, ctx, {
      to: "disputed",
      byRole: ctx.role,
      actorUid: uid,
      now,
      reason,
      disputeNote: note,
    });
    return { status };
  });
}

/**
 * withdrawDispute: M16. Only the person who opened it, only while the other
 * person has not added their side, and never when one of them is blocked,
 * suspended or gone (a hold cannot be undone that way).
 */
export async function withdrawDisputeHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: OrderStatus }> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "disputeId"]);
  const orderId = parseOrderId(data);
  const disputeId = parseDisputeId(data);
  await enforceRateLimit(uid, "withdrawDispute", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId);
    const dispute = ctx.order.dispute as DocumentData | null;
    if (dispute?.id !== disputeId) {
      // A repeat after a lost answer: already taken back by this person.
      const old = (await tx.get(disputeRef(disputeId))).data();
      if (old?.orderId === orderId && old.openedBy === uid && old.resolution === "withdrawn") {
        return { status: ctx.status };
      }
      throw orderChanged();
    }
    requireMove(ctx, "withdrawDispute", now);
    if (dispute.byRole !== ctx.role) throw new HttpsError("permission-denied", "opener-only");
    const statements = (dispute.statements ?? {}) as Record<string, unknown>;
    if (statements[ctx.role === "customer" ? "traveler" : "customer"] === true) throw refused("other-answered");
    const [blocked, other] = await Promise.all([
      readBlocked(tx, uid, ctx.otherId),
      readPerson(tx, ctx.otherId),
    ]);
    if (blocked || !isAvailable(other)) throw refused("cannot-withdraw");
    const status = await move(tx, orderId, ctx, {
      to: dispute.fromStatus as OrderStatus,
      byRole: ctx.role,
      actorUid: uid,
      now,
      reason: "withdrawn",
      resolution: "withdrawn",
      afterHold: true,
    });
    return { status };
  });
}

/**
 * addDisputeStatement: one statement from a person who did not open the
 * problem (both people when the system opened it). Not a move. It also
 * works on the open record of an order that account deletion ended (M21).
 */
export async function addDisputeStatementHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ added: true }> {
  const uid = requireUid(request);
  const data = input(request, ["orderId", "disputeId", "reason", "note"]);
  const orderId = parseOrderId(data);
  const disputeId = parseDisputeId(data);
  const reason = parseOneOf(data.reason, DISPUTE_REASONS, "reason");
  const note = parseText(data.note, "note", ORDER_LIMITS.disputeNoteMax);
  await enforceRateLimit(uid, "addDisputeStatement", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, orderId, { suspendedToo: true });
    const dispute = ctx.order.dispute as DocumentData | null;
    if (!dispute) throw refused("no-problem-open");
    if (dispute.id !== disputeId) throw orderChanged();
    if (((dispute.statements ?? {}) as Record<string, unknown>)[ctx.role] === true) {
      throw new HttpsError("already-exists", "already-answered");
    }
    tx.create(disputeRef(String(dispute.id)).collection("private").doc(`statement_${ctx.role}`), {
      uid,
      reason,
      note,
      createdAt: FieldValue.serverTimestamp(),
    });
    tx.update(orderRef(orderId), {
      [`dispute.statements.${ctx.role}`]: true,
      updatedAt: FieldValue.serverTimestamp(),
    });
    notify(tx, {
      id: `problem_${disputeId}_${ctx.role}`,
      uid: ctx.otherId,
      type: "problem_update",
      params: { requestId: orderId },
    });
    return { added: true as const };
  });
}

/**
 * resolveDispute: M18, admins only (custom claim). On an order that account
 * deletion already ended it only closes the open record. The note is for
 * admins only (the log).
 */
export async function resolveDisputeHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: OrderStatus }> {
  const uid = await requireAdmin(request);
  const data = input(request, ["orderId", "disputeId", "result", "note"]);
  const orderId = parseOrderId(data);
  const disputeId = parseDisputeId(data);
  const result = parseOneOf(data.result, ["completed", "cancelled"] as const, "result");
  const note = requireNote(data.note);
  await enforceRateLimit(uid, "resolveDispute", now);

  return db().runTransaction(async (tx) => {
    const order = (await tx.get(orderRef(orderId))).data();
    if (!order) throw new HttpsError("not-found", "order-not-found");
    await refuseOwn(tx, uid, [order.customerId, order.travelerId]);
    const status = order.status as OrderStatus;
    const dispute = order.dispute as DocumentData | null;
    if (!dispute) throw refused("no-problem-open");
    if (dispute.id !== disputeId) throw orderChanged();
    let after = status;
    if (isFinalOrder(status)) {
      tx.set(
        disputeRef(String(dispute.id)),
        { status: "resolved", resolution: `admin_${result}`, resolvedAt: Timestamp.fromDate(now) },
        { merge: true },
      );
      tx.update(orderRef(orderId), { dispute: null, updatedAt: FieldValue.serverTimestamp() });
      for (const role of ["customer", "traveler"] as const) {
        notify(tx, {
          id: `problem_${disputeId}_closed_${role}`,
          uid: String(role === "customer" ? order.customerId : order.travelerId),
          type: "problem_update",
          params: { requestId: orderId },
        });
      }
    } else {
      if (!findMove("resolveDispute", status, "admin", result)) throw refused("move-not-allowed");
      after = writeMove(
        tx,
        orderId,
        await prepareMove(tx, orderId, order, {
          to: result,
          byRole: "admin",
          actorUid: uid,
          now,
          reason: "admin_decision",
          closeReason: "admin_decision",
          resolution: `admin_${result}`,
        }),
      );
    }
    adminLog(tx, {
      adminUid: uid,
      action: "resolve_dispute",
      target: `orders/${orderId}`,
      targetUids: [String(order.customerId), String(order.travelerId)],
      before: status,
      after: `admin_${result}`,
      note,
    });
    return { status: after };
  });
}

// ---------------------------------------------------------- scheduled job

export interface OrderJobResult {
  expired: number;
  held: number;
  completed: number;
  failed: number;
}

/**
 * Part of the 15-minute job: M10, M12, M13, M14. One transaction per order
 * that reads it again. Pages with a cursor, and a broken order is logged
 * and skipped, so it can never stop the others.
 */
export async function runOrderLifecycle(now: Date = new Date(), pageSize = 200): Promise<OrderJobResult> {
  const firestore = db();
  const result: OrderJobResult = { expired: 0, held: 0, completed: 0, failed: 0 };
  let last: QueryDocumentSnapshot | null = null;
  for (let pass = 0; pass < 100; pass++) {
    let query = firestore
      .collection("orders")
      .where("deadlineAt", "<=", Timestamp.fromDate(now))
      .orderBy("deadlineAt")
      .limit(pageSize);
    if (last) query = query.startAfter(last);
    const page = await query.get();
    for (const doc of page.docs) {
      try {
        const to = await firestore.runTransaction(async (tx) => {
          const order = (await tx.get(doc.ref)).data();
          if (!order || !isLate(order, now)) return null;
          const next = deadlineMove(order.status as OrderStatus);
          if (!next) return null;
          const prepared = await prepareMove(tx, doc.id, order, {
            to: next,
            byRole: "system",
            actorUid: null,
            now,
            reason: next === "disputed" ? ON_HOLD : next === "expired" ? "order_expired" : null,
            auditReason: "deadline",
            closeReason: next === "expired" ? "order_expired" : undefined,
          });
          return writeMove(tx, doc.id, prepared);
        });
        if (to === "expired") result.expired++;
        if (to === "disputed") result.held++;
        if (to === "completed") result.completed++;
      } catch (error) {
        result.failed++;
        logger.error("order deadline failed", { orderId: doc.id, code: errorCode(error) });
      }
    }
    if (page.size < pageSize) break;
    last = page.docs[page.docs.length - 1];
  }
  logger.info("order lifecycle run", result);
  return result;
}

// -------------------------------------------------------- account deletion

/**
 * Clears the deleted person's own words on problem records (their note and
 * their statement). The records, reasons and copied chat text stay for
 * moderation (as for reports, ADR 0009). The orders themselves are handled
 * by deleteRequestData, which must run first.
 */
export async function deleteOrderData(uid: string): Promise<void> {
  const firestore = db();
  for (const [field, role] of [["customerId", "customer"], ["travelerId", "traveler"]] as const) {
    const snap = await firestore.collection("disputes").where(field, "==", uid).get();
    for (const doc of snap.docs) {
      if (doc.get("openedBy") === uid) await doc.ref.update({ note: null });
      const statement = doc.ref.collection("private").doc(`statement_${role}`);
      if ((await statement.get()).exists) await statement.update({ note: null });
    }
  }
}
