/* eslint-disable @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-return,
   @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-call --
   Firestore test data is untyped. */
/**
 * Phase 7: orders and delivery (docs/order-state-machine.md). Runs against
 * the Firestore, Auth and Storage emulators. Every status x action x role
 * is checked against the move table; the table itself is checked against
 * the document in order_moves.test.ts.
 */
import { randomUUID } from "node:crypto";

import { GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { afterAll, beforeEach, describe, expect, it } from "vitest";

import { deleteMyAccountHandler } from "../src/account";
import { blockUserHandler, chatAccess, sendMessageHandler, sharePhoneHandler, unblockUserHandler } from "../src/chat";
import { ORDER_LIMITS, RATE_LIMITS } from "../src/config";
import { newConversation } from "../src/conversations";
import { hashDeliveryCode } from "../src/delivery_code";
import { adminAuth, db } from "../src/firebase";
import {
  AFTER_PURCHASE,
  BEFORE_PURCHASE,
  FINAL_ORDER_STATUSES,
  HANDED_OVER,
  ORDER_STATUSES,
  OrderStatus,
  OrderTrigger,
  deadlineFor,
  findMove,
  isFinalOrder,
} from "../src/order_moves";
import {
  addDisputeStatementHandler,
  advanceOrderHandler,
  agreeMeetingPointHandler,
  cancelOrderHandler,
  confirmReceiptHandler,
  createDeliveryCodeHandler,
  openDisputeHandler,
  resolveDisputeHandler,
  runOrderLifecycle,
  setMeetingPointHandler,
  submitDeliveryCodeHandler,
  withdrawDisputeHandler,
} from "../src/orders";
import { acceptOfferHandler, createRequestHandler, makeOfferHandler, syncTripRequests } from "../src/requests";
import { cancelTripHandler, publishTripHandler, runTripLifecycle } from "../src/trips";
import { cleanUpSuspended } from "../src/suspension";
import { makeAdmin, suspend } from "./helpers/accounts";

const HOUR = 3600_000;
const NOW = new Date("2027-01-10T09:00:00Z");
/** The trip leaves at NOW + 2 h and returns at NOW + 30 h. */
const RETURN = new Date(NOW.getTime() + 30 * HOUR);
const at = (hours: number, base = NOW): Date => new Date(base.getTime() + hours * HOUR);

type Handler = (r: CallableRequest<unknown>, now?: Date) => Promise<unknown>;

function call(uid: string | null, data: unknown = {}, claims: Record<string, unknown> = {}): CallableRequest<unknown> {
  return {
    data,
    auth: uid ? { uid, token: { auth_time: Math.floor(Date.now() / 1000), ...claims } } : undefined,
  } as unknown as CallableRequest<unknown>;
}

const profile = {
  displayName: "Alice",
  photoPath: null,
  city: "doha",
  bio: null,
  verificationLevel: 1,
  ratingAvg: 0,
  ratingCount: 0,
  completedOrders: 0,
};

async function clearAll(): Promise<void> {
  const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  if (!host) throw new Error("Run with the Firebase emulators (FIRESTORE_EMULATOR_HOST missing)");
  await fetch(`http://${host}/emulator/v1/projects/${projectId}/databases/(default)/documents`, { method: "DELETE" });
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
}

async function expectCode(promise: Promise<unknown>, code: string, message?: string): Promise<void> {
  await expect(promise).rejects.toMatchObject(message ? { code, message } : { code });
}

const order = async (id: string): Promise<FirebaseFirestore.DocumentData> => (await db().doc(`orders/${id}`).get()).data()!;
const requestOf = async (id: string): Promise<FirebaseFirestore.DocumentData> =>
  (await db().doc(`trip_requests/${id}`).get()).data()!;
const conv = async (id: string): Promise<FirebaseFirestore.DocumentData> =>
  (await db().doc(`conversations/${id}`).get()).data()!;
const secrets = async (id: string): Promise<FirebaseFirestore.DocumentData | undefined> =>
  (await db().doc(`order_secrets/${id}`).get()).data();
const events = async (id: string): Promise<FirebaseFirestore.DocumentData[]> =>
  (await db().collection(`orders/${id}/events`).orderBy("version").get()).docs.map((d) => d.data());
const places = async (tripId: string): Promise<number> =>
  Number((await db().doc(`trips/${tripId}`).get()).get("acceptedRequests"));
const completedOrders = async (uid: string): Promise<number> =>
  Number((await db().doc(`users/${uid}`).get()).get("completedOrders"));

/** A real agreed order, made with the real callables. */
async function agree(
  options: { customer?: string; deliveryMethod?: string; by?: "trav" | "cust"; tripId?: string } = {},
): Promise<{ id: string; tripId: string }> {
  const { customer = "cust", deliveryMethod = "meetPublic", by = "trav" } = options;
  const tripId =
    options.tripId ??
    (
      await publishTripHandler(
        call("trav", {
          placeId: "villaggio",
          category: "malls",
          departureAt: at(2).getTime(),
          expectedReturnAt: RETURN.getTime(),
          startAreaId: "doha",
          deliveryMethods: ["meetPublic", "deliverToCustomer"],
          capacity: { maxRequests: 3, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 },
          minServiceFeeQar: 10,
          notes: null,
        }),
        NOW,
      )
    ).tripId;
  const { requestId } = await createRequestHandler(
    call(customer, {
      tripId,
      itemName: "Starbucks coffee",
      description: null,
      quantity: 2,
      estimatedPriceQar: 40,
      maxBudgetQar: 50,
      suggestedFeeQar: 15,
      productUrl: null,
      brand: null,
      altAllowed: true,
      deliveryMethod,
      instructions: null,
      allowedItemConfirmed: true,
    }),
    NOW,
  );
  let offerId = String((await requestOf(requestId)).openOfferId);
  if (by === "cust") {
    offerId = (
      await makeOfferHandler(call("trav", { requestId, feeQar: 15, replacesOfferId: offerId }), NOW)
    ).offerId;
  }
  await acceptOfferHandler(call(by === "trav" ? "trav" : customer, { requestId, offerId, feeQar: 15 }), NOW);
  return { id: requestId, tripId };
}

const advance = (id: string, from: OrderStatus, to: OrderStatus, now = at(3), uid = "trav"): Promise<unknown> =>
  advanceOrderHandler(call(uid, { orderId: id, fromStatus: from, toStatus: to }), now);
const buy = (id: string): Promise<unknown> => advance(id, "traveler_accepted", "item_purchased");
const ready = async (id: string): Promise<void> => {
  await buy(id);
  await advance(id, "item_purchased", "ready_for_handover");
};
const code = async (id: string, now = at(4)): Promise<string> =>
  (await createDeliveryCodeHandler(call("cust", { orderId: id }), now)).code;
const submit = (id: string, value: string, now = at(4)): ReturnType<typeof submitDeliveryCodeHandler> =>
  submitDeliveryCodeHandler(call("trav", { orderId: id, code: value }), now);
const wrong = (real: string): string => String((Number(real) + 1) % 1_000_000).padStart(6, "0");
const deliver = async (id: string): Promise<void> => {
  await ready(id);
  expect(await submit(id, await code(id))).toMatchObject({ result: "delivered" });
};
const problem = (id: string, uid: string, from: OrderStatus, now = at(5)): Promise<unknown> =>
  openDisputeHandler(call(uid, { orderId: id, fromStatus: from, reason: "wrong_item", note: "It is tea" }), now);

/** Takes back the problem that is open now. */
const withdraw = async (uid: string, id: string, now: Date): Promise<unknown> =>
  withdrawDisputeHandler(call(uid, { orderId: id, disputeId: String((await order(id)).dispute?.id ?? "none") }), now);

/** A call about the problem that is open now. */
const onProblem = async <T>(
  handler: (r: CallableRequest<unknown>, now?: Date) => Promise<T>,
  uid: string,
  id: string,
  data: Record<string, unknown>,
  now: Date,
  claims: Record<string, unknown> = {},
): Promise<T> =>
  handler(call(uid, { orderId: id, disputeId: String((await order(id)).dispute?.id ?? "none"), ...data }, claims), now);

/**
 * Writes an order straight into `status` (tests only), for the checks that
 * start at every status.
 */
async function force(id: string, status: OrderStatus, extra: Record<string, unknown> = {}): Promise<void> {
  const purchasedAt = BEFORE_PURCHASE.includes(status) ? null : at(3);
  const deliveredAt = HANDED_OVER.includes(status) || status === "completed" ? at(4) : null;
  const deadline = deadlineFor(status, { now: at(3), tripReturnAt: RETURN, purchasedAt, deliveredAt });
  await db()
    .doc(`orders/${id}`)
    .update({
      status,
      purchasedAt: purchasedAt ? Timestamp.fromDate(purchasedAt) : null,
      deliveredAt: deliveredAt ? Timestamp.fromDate(deliveredAt) : null,
      deadlineAt: deadline ? Timestamp.fromDate(deadline) : null,
      meetingPoint: { type: "address", address: "Zone 55, Street 1", byRole: "customer", agreed: true, version: 1 },
      dispute:
        status === "disputed"
          ? {
              id: `${id}_d`,
              byRole: "customer",
              reason: "wrong_item",
              fromStatus: "item_purchased",
              statements: { customer: true, traveler: false },
            }
          : null,
      ...extra,
    });
  if (status === "disputed") {
    await db().doc(`disputes/${id}_d`).set({
      orderId: id, customerId: "cust", travelerId: "trav", openedBy: "cust", note: "It is tea", status: "open",
    });
  }
  // A clean start each time: chat open and the place taken.
  if (!isFinalOrder(status)) {
    await db().doc(`conversations/${id}`).update({ state: "open" });
    const trip = db().doc(`trips/${String((await order(id)).tripId)}`);
    if ((await trip.get()).exists) await trip.update({ acceptedRequests: 1 });
  }
  await db().doc(`trip_requests/${id}`).update({
    orderStatus: status,
    ...(status === "cancelled" || status === "expired" ? { status: "cancelled" } : {}),
  });
  if (status === "ready_for_handover") {
    await db().doc(`order_secrets/${id}`).set({
      codeHash: hashDeliveryCode(id, "482913"),
      expiresAt: Timestamp.fromDate(at(6)),
      wrongTries: 0,
      codesMade: 1,
      wrongTotal: 0,
    });
  }
}

beforeEach(async () => {
  await clearAll();
  const phones: Record<string, string> = { trav: "+97455500001", cust: "+97455500002", cust2: "+97455500003" };
  for (const uid of ["trav", "cust", "cust2", "boss"]) {
    await adminAuth().createUser({ uid, email: `${uid}@example.com`, ...(phones[uid] ? { phoneNumber: phones[uid] } : {}) });
    await db().doc(`users/${uid}`).set({ ...profile, displayName: uid });
  }
  await makeAdmin("boss");
  await db().doc("places/villaggio").set({
    name: { ar: "فيلاجيو", en: "Villaggio Mall" },
    category: "malls",
    areaId: "al_rayyan",
    areaName: { ar: "الريان", en: "Al Rayyan" },
    point: new GeoPoint(25.26, 51.44),
    isSample: true,
  });
});

afterAll(clearAll);

// ---------------------------------------------------------------- start

describe("the order starts when the fee is agreed", () => {
  it("M2: the traveler accepts, so no second confirm is needed", async () => {
    const { id, tripId } = await agree();
    expect(await order(id)).toMatchObject({
      requestId: id,
      tripId,
      customerId: "cust",
      travelerId: "trav",
      agreedFeeQar: 15,
      status: "traveler_accepted",
      version: 1,
      deliveryMethod: "meetPublic",
      dispute: null,
      meetingPoint: null,
    });
    expect((await order(id)).deadlineAt.toDate()).toEqual(at(42));
    expect((await requestOf(id)).orderStatus).toBe("traveler_accepted");
    expect(await events(id)).toMatchObject([{ version: 1, from: null, to: "traveler_accepted", byRole: "traveler" }]);
  });

  it("M1: the customer accepts, so the traveler still confirms (12 h)", async () => {
    const { id } = await agree({ by: "cust" });
    expect((await order(id)).status).toBe("quote_accepted");
    expect((await order(id)).deadlineAt.toDate()).toEqual(at(12));
    await advance(id, "quote_accepted", "traveler_accepted", at(1));
    expect((await order(id)).deadlineAt.toDate()).toEqual(at(42));
  });
});

// ------------------------------------------- every status, action, role

describe("every status x action x role follows the move table", () => {
  interface Action {
    name: string;
    trigger: OrderTrigger;
    to?: OrderStatus;
    run: (uid: string, id: string, from: OrderStatus) => Promise<unknown>;
  }
  const adv = (to: OrderStatus): Action => ({
    name: `advance to ${to}`,
    trigger: "advanceOrder",
    to,
    run: (uid, id, from) => advanceOrderHandler(call(uid, { orderId: id, fromStatus: from, toStatus: to }), at(4)),
  });
  const actions: Action[] = [
    ...ORDER_STATUSES.map(adv),
    {
      name: "cancel",
      trigger: "cancelOrder",
      to: "cancelled",
      run: (uid, id, from) => cancelOrderHandler(call(uid, { orderId: id, fromStatus: from, reason: "other" }), at(4)),
    },
    {
      name: "submit code",
      trigger: "submitDeliveryCode",
      to: "delivered",
      run: (uid, id) => submitDeliveryCodeHandler(call(uid, { orderId: id, code: "482913" }), at(4)),
    },
    {
      name: "confirm receipt",
      trigger: "confirmReceipt",
      to: "customer_confirmed",
      run: (uid, id, from) => confirmReceiptHandler(call(uid, { orderId: id, fromStatus: from }), at(4)),
    },
    {
      name: "open a problem",
      trigger: "openDispute",
      to: "disputed",
      run: (uid, id, from) =>
        openDisputeHandler(call(uid, { orderId: id, fromStatus: from, reason: "damaged", note: null }), at(4)),
    },
    {
      name: "withdraw a problem",
      trigger: "withdrawDispute",
      run: (uid, id) => withdraw(uid, id, at(4)),
    },
    {
      name: "resolve as completed",
      trigger: "resolveDispute",
      to: "completed",
      run: (uid, id) =>
        onProblem(resolveDisputeHandler, uid, id, { result: "completed", note: "Both agree" }, at(4), uid === "boss" ? { admin: true } : {}),
    },
  ];
  const roles = { cust: "customer", trav: "traveler", boss: "admin", cust2: "stranger" } as const;

  it.each(ORDER_STATUSES)("from %s", async (status) => {
    const { id, tripId } = await agree();
    let allowed = 0;
    for (const action of actions) {
      for (const [uid, role] of Object.entries(roles)) {
        await force(id, status);
        await db().doc("rate_limits/" + uid).delete();
        const before = await order(id);
        const count = (await events(id)).length;
        const sides = async (): Promise<unknown> => {
          const request = await requestOf(id);
          delete request.updatedAt;
          return [request, await secrets(id), (await conv(id)).state, await places(tripId)];
        };
        const sidesBefore = await sides();
        const outcome = await action.run(uid, id, status).then(() => "ok", () => "refused");
        const after = await order(id);
        const label = `${status} ${action.name} by ${role}`;
        // M16 is only for the person who opened the problem (here the customer).
        const notOpener = action.trigger === "withdrawDispute" && uid !== "cust";
        const move = role === "stranger" || notOpener ? null : findMove(action.trigger, status, role, action.to);
        if (move) {
          allowed++;
          expect([label, outcome]).toEqual([label, "ok"]);
          const to = action.to ?? "item_purchased"; // withdraw: the status before the hold
          expect([label, after.status, after.version]).toEqual([label, to, Number(before.version) + 1]);
          expect((await requestOf(id)).orderStatus).toBe(to);
          expect(await events(id)).toHaveLength(count + 1);
        } else {
          // Refused, or one of the listed repeats, which writes nothing.
          const handed = action.trigger === "submitDeliveryCode" && HANDED_OVER.includes(status);
          const repeat =
            role !== "stranger" &&
            ((handed && role === "traveler") ||
              (action.trigger === "confirmReceipt" && role === "customer" && status === "customer_confirmed") ||
              (action.trigger === "openDispute" && role === "customer" && status === "disputed"));
          expect([label, outcome]).toEqual([label, repeat ? "ok" : "refused"]);
          expect([label, after]).toEqual([label, before]);
          expect(await events(id)).toHaveLength(count);
          expect([label, await sides()]).toEqual([label, sidesBefore]);
        }
      }
    }
    expect(allowed > 0).toBe(!isFinalOrder(status));
  }, 120_000);

  it("a stranger and a guest get the same answers as for a missing order", async () => {
    const { id } = await agree();
    const calls: [Handler, Record<string, unknown>][] = [
      [advanceOrderHandler, { fromStatus: "traveler_accepted", toStatus: "shopping" }],
      [cancelOrderHandler, { fromStatus: "traveler_accepted", reason: "other" }],
      [setMeetingPointHandler, { type: "place", placeId: "villaggio" }],
      [agreeMeetingPointHandler, { version: 1 }],
      [createDeliveryCodeHandler, {}],
      [submitDeliveryCodeHandler, { code: "123456" }],
      [confirmReceiptHandler, { fromStatus: "delivered" }],
      [openDisputeHandler, { fromStatus: "delivered", reason: "other" }],
      [withdrawDisputeHandler, { disputeId: "d1" }],
      [addDisputeStatementHandler, { disputeId: "d1", reason: "other" }],
    ];
    for (const [handler, data] of calls) {
      await expectCode(handler(call("cust2", { orderId: id, ...data }), at(3)), "not-found", "order-not-found");
      await expectCode(handler(call("cust2", { orderId: "missing", ...data }), at(3)), "not-found", "order-not-found");
      await expectCode(handler(call(null, { orderId: id, ...data }), at(3)), "unauthenticated");
      await expectCode(handler(call("cust", { orderId: id, status: "completed", ...data }), at(3)), "invalid-argument", "invalid-status");
      await expectCode(handler(call("cust", { ...data, orderId: "../x" }), at(3)), "invalid-argument", "invalid-orderId");
    }
    await suspend("trav");
    await expectCode(advance(id, "traveler_accepted", "shopping"), "permission-denied", "account-suspended");
  });

  it.each(ORDER_STATUSES)("a delivery code can be made only when ready: %s", async (status) => {
    const { id } = await agree();
    await force(id, status);
    if (status === "ready_for_handover") await expect(code(id)).resolves.toMatch(/^[0-9]{6}$/);
    else await expectCode(code(id), "failed-precondition", "not-ready");
  });

  it.each(["cancelled", "missing"])("M3, M4, M5 are refused when the trip is %s", async (state) => {
    const { id, tripId } = await agree();
    const steps: [OrderStatus, OrderStatus][] = [
      ["quote_accepted", "traveler_accepted"],
      ["traveler_accepted", "shopping"],
      ["traveler_accepted", "item_purchased"],
      ["shopping", "item_purchased"],
    ];
    const trip = db().doc(`trips/${tripId}`);
    if (state === "cancelled") await trip.update({ status: "cancelled" });
    else await trip.delete();
    for (const [from, to] of steps) {
      await force(id, from);
      const before = await order(id);
      await expectCode(advance(id, from, to), "failed-precondition", "trip-closed");
      expect(await order(id)).toEqual(before);
    }
  });

  it("order-changed when the app saw an old status; a repeat writes nothing", async () => {
    const { id } = await agree();
    await expectCode(advance(id, "shopping", "item_purchased"), "aborted", "order-changed");
    await advance(id, "traveler_accepted", "shopping");
    await expect(advance(id, "traveler_accepted", "shopping")).resolves.toEqual({ status: "shopping" });
    await expectCode(
      cancelOrderHandler(call("cust", { orderId: id, fromStatus: "traveler_accepted", reason: "other" }), at(3)),
      "aborted",
      "order-changed",
    );
    expect((await order(id)).version).toBe(2);
  });
});

// ---------------------------------------------------------- happy path

describe("agreed to completed", () => {
  it("runs through every step, counts once for both people, and closes the chat", async () => {
    const { id, tripId } = await agree({ by: "cust" });
    await sharePhoneHandler(call("cust", { requestId: id }), NOW);
    await advance(id, "quote_accepted", "traveler_accepted", at(1));
    await advance(id, "traveler_accepted", "shopping");
    await advance(id, "shopping", "item_purchased");
    await advance(id, "item_purchased", "ready_for_handover");
    expect(await submit(id, await code(id))).toEqual({ result: "delivered", triesLeft: 0 });
    await expect(submit(id, "000000")).resolves.toMatchObject({ result: "delivered" }); // repeat
    await confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "delivered" }), at(6));
    expect((await order(id)).deadlineAt.toDate()).toEqual(at(28)); // 24 h after delivery, not after the tap
    expect((await conv(id)).state).toBe("open");
    expect(await runOrderLifecycle(at(27.9))).toMatchObject({ completed: 0 });
    expect(await runOrderLifecycle(at(28))).toMatchObject({ completed: 1, failed: 0 });
    expect(await runOrderLifecycle(at(29))).toMatchObject({ completed: 0 });
    expect(await order(id)).toMatchObject({ status: "completed", deadlineAt: null, meetingPoint: null });
    expect(await completedOrders("cust")).toBe(1);
    expect(await completedOrders("trav")).toBe(1);
    expect((await conv(id)).state).toBe("read_only");
    expect((await db().collection(`conversations/${id}/shared_phones`).get()).size).toBe(0);
    expect(await secrets(id)).toBeUndefined();
    expect(await places(tripId)).toBe(1); // the place was used
    expect((await events(id)).map((e) => e.to)).toEqual([
      "quote_accepted", "traveler_accepted", "shopping", "item_purchased", "ready_for_handover", "delivered",
      "customer_confirmed", "completed",
    ]);
    const log = await db().collection("audit_log").where("orderId", "==", id).get();
    expect(log.size).toBe(8);
    expect(JSON.stringify(log.docs.map((d) => d.data()))).not.toMatch(/Starbucks|974555/);
  });

  it("shopping and buying start 1 hour before departure at the earliest", async () => {
    const { id } = await agree();
    const early = new Date(at(1).getTime() - 1);
    await expectCode(advance(id, "traveler_accepted", "shopping", early), "failed-precondition", "trip-not-started");
    await expectCode(advance(id, "traveler_accepted", "item_purchased", early), "failed-precondition", "trip-not-started");
    await advance(id, "traveler_accepted", "item_purchased", at(1));
  });
});

// ---------------------------------------------------------- cancel (D2)

describe("cancel (D2)", () => {
  it.each(["cust", "trav"])("%s cancels before purchase: place back, chat closed, reason kept", async (uid) => {
    const { id, tripId } = await agree();
    expect(await places(tripId)).toBe(1);
    const by = uid === "cust" ? "by_customer" : "by_traveler";
    const go = (): Promise<unknown> =>
      cancelOrderHandler(call(uid, { orderId: id, fromStatus: "traveler_accepted", reason: "changed_plans" }), at(1));
    await go();
    await go(); // a repeat gives the place back only once
    expect(await order(id)).toMatchObject({ status: "cancelled", closeReason: by, version: 2 });
    expect(await requestOf(id)).toMatchObject({ status: "cancelled", orderStatus: "cancelled", closeReason: by });
    expect(await places(tripId)).toBe(0);
    expect((await conv(id)).state).toBe("read_only");
    expect((await events(id))[1]).toMatchObject({ reason: "changed_plans", byRole: uid === "cust" ? "customer" : "traveler" });
  });

  it("cancel and purchase at the same moment: one wins, and the place count fits", async () => {
    const { id, tripId } = await agree();
    await Promise.allSettled([
      buy(id),
      cancelOrderHandler(call("cust", { orderId: id, fromStatus: "traveler_accepted", reason: "other" }), at(3)),
    ]);
    const o = await order(id);
    expect(o.version).toBe(2);
    expect(["item_purchased", "cancelled"]).toContain(o.status);
    expect(await places(tripId)).toBe(o.status === "cancelled" ? 0 : 1);
  });

  it("a trip with a bought item, or one on hold, cannot be cancelled", async () => {
    const { id, tripId } = await agree();
    for (const status of [...AFTER_PURCHASE, "disputed"] as OrderStatus[]) {
      await force(id, status);
      await expectCode(cancelTripHandler(call("trav", { tripId }), at(3)), "failed-precondition", "has-purchased-orders");
    }
    await force(id, "delivered");
    await expect(cancelTripHandler(call("trav", { tripId }), at(3))).resolves.toEqual({ status: "cancelled" });
  });

  it("trip cancel and purchase at the same moment never leave a bought item on a cancelled trip", async () => {
    const { id, tripId } = await agree();
    await Promise.allSettled([buy(id), cancelTripHandler(call("trav", { tripId }), at(3))]);
    await syncTripRequests(tripId);
    const trip = (await db().doc(`trips/${tripId}`).get()).get("status");
    expect((await order(id)).status).toBe(trip === "cancelled" ? "cancelled" : "item_purchased");
  });

  it("the trip's own end does not touch the order", async () => {
    const { id, tripId } = await agree();
    await runTripLifecycle(at(31));
    await syncTripRequests(tripId);
    expect((await order(id)).status).toBe("traveler_accepted");
    await advance(id, "traveler_accepted", "item_purchased", at(32));
  });
});

// -------------------------------------------------------- delivery code

describe("delivery code (D3)", () => {
  it("only the customer gets it, only when ready; only a hash is stored", async () => {
    const { id } = await agree();
    await expectCode(code(id), "failed-precondition", "not-ready");
    await ready(id);
    await expectCode(createDeliveryCodeHandler(call("trav", { orderId: id }), at(4)), "permission-denied", "customer-only");
    const answer = await createDeliveryCodeHandler(call("cust", { orderId: id }), at(4));
    expect(answer.code).toMatch(/^[0-9]{6}$/);
    expect(answer.expiresAt).toBe(at(4).getTime() + 10 * 60_000);
    await expectCode(submitDeliveryCodeHandler(call("cust", { orderId: id, code: answer.code }), at(4)), "permission-denied", "traveler-only");
    // The plain code is in no document that anyone, or an admin, can open.
    const all = [
      await order(id), await requestOf(id), await conv(id), await secrets(id), await events(id),
      (await db().collection("audit_log").get()).docs.map((d) => d.data()),
    ];
    expect(JSON.stringify(all)).not.toContain(answer.code);
    // Also not after a wrong try and the delivery.
    await sendMessageHandler(call("trav", { requestId: id, clientMessageId: randomUUID(), kind: "text", text: "Hi" }), at(4));
    await submit(id, wrong(answer.code));
    expect(JSON.stringify([await order(id), await secrets(id), await events(id)])).not.toContain(wrong(answer.code));
    await submit(id, answer.code);
    const later = [
      await order(id), await requestOf(id), await secrets(id), await events(id),
      (await db().collection("audit_log").get()).docs.map((d) => d.data()),
      (await db().collection(`conversations/${id}/messages`).get()).docs.map((d) => d.data()),
    ];
    expect(JSON.stringify(later)).not.toContain(answer.code);
  });

  it("wrong tries are counted; the 5th kills the code; a new code gives 5 new tries", async () => {
    const { id } = await agree();
    await ready(id);
    const real = await code(id);
    for (const left of [4, 3, 2, 1, 0]) {
      expect(await submit(id, wrong(real))).toEqual({ result: "wrong", triesLeft: left });
    }
    // Counted for the "To check" page (Phase 10).
    const counts = (await db().doc("safety_counts/trav").get()).get("wrongCodes") as Record<string, number>;
    expect(Object.values(counts)).toEqual([5]);
    expect(await submit(id, real)).toEqual({ result: "expired", triesLeft: 0 });
    const next = await code(id);
    expect((await submit(id, wrong(next))).triesLeft).toBe(4);
    expect((await submit(id, next)).result).toBe("delivered");
    expect((await secrets(id))?.codeHash).toBeNull();
  });

  it("expires after 10 minutes; an old code stops working when a new one is made", async () => {
    const { id } = await agree();
    await ready(id);
    expect((await submit(id, "123456")).result).toBe("expired"); // no code yet
    const first = await code(id);
    expect((await submit(id, first, new Date(at(4).getTime() + 10 * 60_000))).result).toBe("expired");
    let second = await code(id);
    if (second === first) second = await code(id);
    expect((await submit(id, first)).result).toBe("wrong");
    expect((await submit(id, second)).result).toBe("delivered");
  });

  it("Arabic digits work; anything but 6 digits is refused", async () => {
    const { id } = await agree();
    await ready(id);
    for (const bad of ["12345", "1234567", "abcdef", "", 123456, null]) {
      await expectCode(submitDeliveryCodeHandler(call("trav", { orderId: id, code: bad }), at(4)), "invalid-argument", "invalid-code");
    }
    const arabic = (await code(id)).replace(/[0-9]/g, (d) => String.fromCharCode(0x0660 + Number(d)));
    expect((await submit(id, arabic)).result).toBe("delivered");
  });

  it("at most 10 codes and 20 wrong tries per order; a hold does not give new tries", async () => {
    const { id } = await agree();
    await ready(id);
    await db().doc(`order_secrets/${id}`).set({ codesMade: 9, wrongTotal: 18 }, { merge: true });
    const real = await code(id);
    await expectCode(code(id), "resource-exhausted", "code-locked");
    expect(await submit(id, wrong(real))).toEqual({ result: "wrong", triesLeft: 1 });
    await problem(id, "trav", "ready_for_handover");
    await withdraw("trav", id, at(5));
    expect(await secrets(id)).toMatchObject({ codeHash: null, codesMade: 10, wrongTotal: 19 });
    await expectCode(code(id), "resource-exhausted", "code-locked");
    await db().doc(`order_secrets/${id}`).update({ wrongTotal: 20 });
    expect((await submit(id, real)).result).toBe("locked");
    // The other way out always works.
    await expect(
      confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "ready_for_handover" }), at(5)),
    ).resolves.toEqual({ status: "customer_confirmed" });
  });

  it("two tries at the same moment: both are counted; two right ones deliver once", async () => {
    const { id } = await agree();
    await ready(id);
    const real = await code(id);
    await Promise.all([submit(id, wrong(real)), submit(id, wrong(real))]);
    expect(await secrets(id)).toMatchObject({ wrongTries: 2, wrongTotal: 2 });
    const both = await Promise.all([submit(id, real), submit(id, real)]);
    expect(both.map((b) => b.result)).toEqual(["delivered", "delivered"]);
    expect((await events(id)).filter((e) => e.to === "delivered")).toHaveLength(1);
  });

  it("the live code is refused in the customer's chat and meeting text, never in the traveler's", async () => {
    const { id } = await agree();
    await ready(id);
    const real = await code(id);
    const say = (uid: string, text: string, now = at(4)): Promise<unknown> =>
      sendMessageHandler(call(uid, { requestId: id, clientMessageId: randomUUID(), kind: "text", text }), now);
    await expectCode(say("cust", `it is ${real.slice(0, 3)} ${real.slice(3)}`), "invalid-argument", "code-in-text");
    await expectCode(say("cust", `${real.slice(0, 3)},${real.slice(3)}`), "invalid-argument", "code-in-text");
    await expect(say("trav", `is it ${real}?`)).resolves.toBeDefined();
    const meet = (uid: string): Promise<unknown> =>
      setMeetingPointHandler(call(uid, { orderId: id, type: "place", placeId: "villaggio", note: `Gate ${real}` }), at(4));
    await expectCode(meet("cust"), "invalid-argument", "code-in-text");
    await expect(meet("trav")).resolves.toBeDefined();
    // After it expired the number means nothing.
    await expect(say("cust", real, at(5))).resolves.toBeDefined();
  });
});

// -------------------------------------------------------- meeting point

describe("meeting point", () => {
  const set = (uid: string, id: string, data: Record<string, unknown>, now = at(3)): ReturnType<typeof setMeetingPointHandler> =>
    setMeetingPointHandler(call(uid, { orderId: id, ...data }), now);
  const place = { type: "place", placeId: "villaggio", note: "Gate 3", meetAt: at(5).getTime() };

  it("one suggests, the other agrees to the version they saw; a change starts again", async () => {
    const { id } = await agree();
    expect(await set("trav", id, place)).toEqual({ version: 1 });
    expect((await order(id)).meetingPoint).toMatchObject({
      type: "place", placeName: { en: "Villaggio Mall" }, note: "Gate 3", byRole: "traveler", agreed: false,
    });
    await expectCode(agreeMeetingPointHandler(call("trav", { orderId: id, version: 1 }), at(3)), "failed-precondition", "own-meeting-point");
    await agreeMeetingPointHandler(call("cust", { orderId: id, version: 1 }), at(3));
    expect((await order(id)).meetingPoint.agreed).toBe(true);
    expect(await set("cust", id, { ...place, note: null })).toEqual({ version: 2 });
    expect((await order(id)).meetingPoint).toMatchObject({ agreed: false, byRole: "customer" });
    await expectCode(agreeMeetingPointHandler(call("trav", { orderId: id, version: 1 }), at(3)), "aborted", "order-changed");
    expect((await order(id)).status).toBe("traveler_accepted"); // not a status move
  });

  it("a typed address: only the customer, only 'deliver to customer', only after purchase", async () => {
    const address = { type: "address", address: "Zone 55, Street 1, Building 9" };
    const { id: meet, tripId } = await agree();
    await buy(meet);
    await expectCode(set("cust", meet, address), "failed-precondition", "address-not-allowed");
    const { id } = await agree({ deliveryMethod: "deliverToCustomer", tripId });
    await expectCode(set("cust", id, address), "failed-precondition", "address-too-early");
    await buy(id);
    await expectCode(set("trav", id, address), "failed-precondition", "address-not-allowed");
    await expect(set("cust", id, address)).resolves.toEqual({ version: 1 });
    // Gone at delivery.
    await confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "item_purchased" }), at(4));
    expect((await order(id)).meetingPoint).toBeNull();
  });

  it("bad input is refused", async () => {
    const { id } = await agree();
    await expectCode(set("cust", id, { ...place, placeId: "nowhere" }), "not-found", "place-not-found");
    await expectCode(set("cust", id, { ...place, note: "call 5551 2345" }), "invalid-argument", "contact-info");
    await expectCode(set("cust", id, { ...place, note: "x".repeat(121) }), "invalid-argument", "invalid-note");
    await expectCode(set("cust", id, { ...place, meetAt: at(1).getTime() }), "invalid-argument", "invalid-meetAt");
    await expectCode(set("cust", id, { ...place, address: "Zone 5" }), "invalid-argument", "invalid-address");
    await expectCode(set("cust", id, { type: "address", address: "x" }), "invalid-argument", "invalid-address");
    const max = 40 * 24 * HOUR;
    const when = (ms: number): Promise<unknown> => set("cust", id, { ...place, meetAt: at(3).getTime() + ms });
    await expect(when(-5 * 60_000)).resolves.toBeDefined();
    await expectCode(when(-5 * 60_000 - 1), "invalid-argument", "invalid-meetAt");
    await expect(when(max)).resolves.toBeDefined();
    await expectCode(when(max + 1), "invalid-argument", "invalid-meetAt");
    await expect(set("cust", id, { ...place, note: "x".repeat(120) })).resolves.toBeDefined();
    await expectCode(set("cust", id, { type: "gps", placeId: "villaggio" }), "invalid-argument", "invalid-type");
  });

  it("cannot be written on hold, after delivery, at the end, or when blocked", async () => {
    const { id } = await agree();
    for (const status of ["disputed", ...HANDED_OVER, ...FINAL_ORDER_STATUSES] as OrderStatus[]) {
      await force(id, status);
      await expectCode(set("cust", id, place, at(5)), "failed-precondition", "meeting-closed");
    }
    await force(id, "item_purchased");
    await db().doc("blocks/trav_cust").set({ uid: "trav", blockedUid: "cust" });
    await expectCode(set("cust", id, place, at(5)), "failed-precondition", "meeting-closed");
  });
});

// -------------------------------------------------------------- problems

describe("problems (D4)", () => {
  it("the time given after a hold is not taken away by \"I got it\"", async () => {
    const { id } = await agree();
    await buy(id);
    await force(id, "delivered");
    await problem(id, "cust", "delivered");
    // The hold took much longer than the 24-hour problem window.
    await withdraw("cust", id, at(80));
    expect((await order(id)).deadlineAt.toDate()).toEqual(at(104));
    await confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "delivered" }), at(81));
    const got = await order(id);
    expect(got.status).toBe("customer_confirmed");
    expect(got.deadlineAt.toDate()).toEqual(at(104));
  });

  it("puts the order on hold with a record and the chat as evidence; the opener can take it back", async () => {
    const { id } = await agree();
    await sendMessageHandler(call("cust", { requestId: id, clientMessageId: randomUUID(), kind: "text", text: "Coffee please" }), NOW);
    await buy(id);
    await setMeetingPointHandler(call("trav", { orderId: id, type: "place", placeId: "villaggio" }), at(3));
    await problem(id, "cust", "item_purchased");
    const held = await order(id);
    expect(held).toMatchObject({
      status: "disputed",
      deadlineAt: null,
      meetingPoint: null,
      dispute: { byRole: "customer", reason: "wrong_item", fromStatus: "item_purchased" },
      disputeCounts: { customer: 1, traveler: 0 },
    });
    expect(JSON.stringify(held)).not.toContain("tea"); // the note is not on the order
    const record = db().doc(`disputes/${String(held.dispute.id)}`);
    expect((await record.get()).data()).toMatchObject({ openedBy: "cust", note: "It is tea", status: "open" });
    expect((await record.collection("private").doc("evidence").get()).get("messages")[0].text).toBe("Coffee please");
    expect((await conv(id)).state).toBe("open"); // they can still talk
    await expectCode(withdraw("trav", id, at(6)), "permission-denied", "opener-only");
    await withdraw("cust", id, at(200));
    expect(await order(id)).toMatchObject({ status: "item_purchased", dispute: null });
    expect((await order(id)).deadlineAt.toDate()).toEqual(at(224)); // at least 24 h
    expect((await record.get()).data()).toMatchObject({ status: "resolved", resolution: "withdrawn" });
  });

  it("the other person adds their side once; then it cannot be taken back", async () => {
    const { id } = await agree();
    await buy(id);
    await problem(id, "trav", "item_purchased");
    const side = (uid: string): Promise<unknown> =>
      onProblem(addDisputeStatementHandler, uid, id, { reason: "no_show", note: "I was there" }, at(6));
    await expectCode(side("trav"), "already-exists", "already-answered");
    await side("cust");
    await expectCode(side("cust"), "already-exists", "already-answered");
    await expectCode(withdraw("trav", id, at(6)), "failed-precondition", "other-answered");
    const statement = await db().doc(`disputes/${String((await order(id)).dispute.id)}/private/statement_customer`).get();
    expect(statement.data()).toMatchObject({ uid: "cust", reason: "no_show", note: "I was there" });
  });

  it("at most 2 per person per order; notes with contact details are refused", async () => {
    const { id } = await agree();
    await buy(id);
    for (let i = 0; i < ORDER_LIMITS.disputesPerPerson; i++) {
      await problem(id, "cust", "item_purchased");
      await withdraw("cust", id, at(5));
    }
    await expectCode(problem(id, "cust", "item_purchased"), "resource-exhausted", "disputes-limit");
    await expect(problem(id, "trav", "item_purchased")).resolves.toEqual({ status: "disputed" });
    await expectCode(
      openDisputeHandler(call("cust", { orderId: id, fromStatus: "item_purchased", reason: "other", note: "mail a@b.com" }), at(5)),
      "invalid-argument",
      "contact-info",
    );
  });

  it("M17: 'I got it' ends a hold by the customer or the system, not one by the traveler", async () => {
    const { id } = await agree();
    const got = (): Promise<unknown> => confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "disputed" }), at(300));
    const hold = (byRole: string, fromStatus: string): Promise<void> =>
      force(id, "disputed", { dispute: { id: `${id}_d`, byRole, fromStatus, reason: "x", statements: {} } });
    await hold("traveler", "item_purchased");
    await expectCode(got(), "failed-precondition", "move-not-allowed");
    await hold("customer", "customer_confirmed");
    await expectCode(got(), "failed-precondition", "move-not-allowed");
    await hold("system", "item_purchased");
    await got();
    expect((await order(id)).deadlineAt.toDate()).toEqual(at(324));
  });

  it("the problem window: open until 24 h after delivery, then closed", async () => {
    const { id } = await agree();
    await deliver(id);
    await expectCode(problem(id, "trav", "delivered", at(28)), "failed-precondition", "order-late");
    await expect(problem(id, "trav", "delivered", new Date(at(28).getTime() - 1))).resolves.toEqual({ status: "disputed" });
  });

  it("only an admin who is not in the order decides; it is logged", async () => {
    const { id, tripId } = await agree();
    await buy(id);
    await problem(id, "cust", "item_purchased");
    const decide = (uid: string, claims: Record<string, unknown>, result = "cancelled"): Promise<unknown> =>
      onProblem(resolveDisputeHandler, uid, id, { result, note: "The item came back" }, at(9), claims);
    await expectCode(decide("boss", {}), "permission-denied", "admin-only");
    await expectCode(decide("boss", { admin: "true" }), "permission-denied", "admin-only");
    await expectCode(decide("trav", { admin: true }), "permission-denied", "admin-only");
    await makeAdmin("trav");
    await expectCode(decide("trav", { admin: true }), "permission-denied", "own-content");
    await expectCode(decide("boss", { admin: true }, "disputed"), "invalid-argument", "invalid-result");
    await decide("boss", { admin: true });
    expect(await order(id)).toMatchObject({ status: "cancelled", closeReason: "admin_decision", dispute: null });
    expect(await places(tripId)).toBe(0);
    const log = await db().collection("admin_audit_logs").get();
    expect(log.docs.map((d) => d.data())).toMatchObject([
      { adminUid: "boss", target: `orders/${id}`, before: "disputed", after: "admin_cancelled", note: "The item came back" },
    ]);
  });
});

// ------------------------------------------------------------- deadlines

describe("deadlines and the job (D1)", () => {
  it.each([
    ["quote_accepted", "expired", 12],
    ["traveler_accepted", "expired", 42],
    ["shopping", "expired", 42],
    ["item_purchased", "disputed", 102],
    ["ready_for_handover", "disputed", 102],
    ["delivered", "completed", 28],
    ["customer_confirmed", "completed", 28],
  ] as const)("%s becomes %s one minute late, not one minute early", async (status, to, hours) => {
    const { id, tripId } = await agree({ by: status === "quote_accepted" ? "cust" : "trav" });
    if (status !== "quote_accepted") await force(id, status);
    await runOrderLifecycle(new Date(at(hours).getTime() - 60_000));
    expect((await order(id)).status).toBe(status);
    await runOrderLifecycle(new Date(at(hours).getTime() + 60_000));
    await runOrderLifecycle(new Date(at(hours).getTime() + 120_000)); // safe to run twice
    expect((await order(id)).status).toBe(to);
    expect(await places(tripId)).toBe(to === "expired" ? 0 : 1);
    if (to === "expired") {
      expect(await requestOf(id)).toMatchObject({ status: "cancelled", orderStatus: "expired", closeReason: "order_expired" });
      expect((await conv(id)).state).toBe("read_only");
    }
  });

  it("late, before the job runs: confirm and shopping are refused, buying and cancelling are not", async () => {
    const { id: quote, tripId } = await agree({ by: "cust" });
    await expectCode(advance(quote, "quote_accepted", "traveler_accepted", at(12)), "failed-precondition", "order-late");
    await cancelOrderHandler(call("trav", { orderId: quote, fromStatus: "quote_accepted", reason: "other" }), at(12));
    const { id } = await agree({ tripId });
    await expectCode(advance(id, "traveler_accepted", "shopping", at(42)), "failed-precondition", "order-late");
    await advance(id, "traveler_accepted", "item_purchased", at(42));
    expect((await order(id)).deadlineAt.toDate()).toEqual(at(42 + 72));
  });

  it("late after purchase: here, code, receipt and a problem still work", async () => {
    const late = at(103);
    const run = async (from: OrderStatus, step: (id: string) => Promise<unknown>, to: OrderStatus): Promise<string> => {
      const { id } = await agree();
      await force(id, from);
      if (from === "ready_for_handover") {
        await db().doc(`order_secrets/${id}`).update({ expiresAt: Timestamp.fromDate(at(104)) });
      }
      await step(id);
      expect((await order(id)).status).toBe(to);
      await db().doc("rate_limits/cust").delete();
      return id;
    };
    await run("item_purchased", (id) => advance(id, "item_purchased", "ready_for_handover", late), "ready_for_handover");
    await run("ready_for_handover", (id) => submit(id, "482913", late), "delivered");
    await run("item_purchased", (id) => problem(id, "cust", "item_purchased", late), "disputed");
    const got = await run(
      "item_purchased",
      (id) => confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "item_purchased" }), late),
      "customer_confirmed",
    );
    // "I got it" without a code starts the 24 hours.
    expect((await order(got)).deliveredAt.toDate()).toEqual(late);
    expect((await order(got)).deadlineAt.toDate()).toEqual(at(127));
    await run(
      "delivered",
      (id) => confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "delivered" }), late),
      "customer_confirmed",
    );
  });

  it("two jobs at the same moment count a completed order once", async () => {
    const { id } = await agree();
    await force(id, "delivered");
    await Promise.all([runOrderLifecycle(at(29)), runOrderLifecycle(at(29))]);
    expect((await order(id)).status).toBe("completed");
    expect(await completedOrders("cust")).toBe(1);
    expect(await completedOrders("trav")).toBe(1);
  });

  it("a broken order is skipped and the next ones still run (page size 1)", async () => {
    const { id: a, tripId } = await agree();
    const { id: b } = await agree({ customer: "cust2", tripId });
    await db().doc(`trip_requests/${a}`).delete(); // the update of the copy fails
    const result = await runOrderLifecycle(at(50), 1);
    expect(result).toEqual({ expired: 1, held: 0, completed: 0, failed: 1 });
    expect((await order(b)).status).toBe("expired");
  });

  it("the job and the right code at the same moment: one wins", async () => {
    const { id } = await agree();
    await ready(id);
    const late = at(102);
    const real = await code(id, late);
    await Promise.allSettled([submit(id, real, late), runOrderLifecycle(late)]);
    const o = await order(id);
    expect(["delivered", "disputed"]).toContain(o.status);
    expect(await events(id)).toHaveLength(Number(o.version));
  });
});

// --------------------------------------------------------- system events

describe("block, suspension, account deletion and trip cancel at every status", () => {
  const suspendCustomer = async (): Promise<void> => {
    await suspend("cust");
    await cleanUpSuspended("cust");
  };

  const expectedNews = (event: string, status: OrderStatus): string[] => {
    const early = BEFORE_PURCHASE.includes(status);
    const late = AFTER_PURCHASE.includes(status);
    if (event === "trip" || event === "tripGone") return early ? ["cust:request_closed"] : [];
    if (event === "deletion" || event === "travelerDeletion") {
      if (!early && !late && status !== "disputed") return [];
      return [event === "deletion" ? "trav:request_closed" : "cust:request_closed"];
    }
    if (!early && !late) return [];
    const type = early ? "request_closed" : "order_on_hold";
    return event === "block" ? [`cust:${type}`] : [`cust:${type}`, `trav:${type}`];
  };

  it.each(ORDER_STATUSES)("from %s", async (status) => {
    for (const event of ["block", "suspension", "deletion", "travelerDeletion", "trip", "tripGone"] as const) {
      await clearAll();
      for (const [uid, phone] of [["trav", "+97455500001"], ["cust", "+97455500002"]]) {
        await adminAuth().createUser({ uid, email: `${uid}@example.com`, phoneNumber: phone });
        await db().doc(`users/${uid}`).set({ ...profile, displayName: uid });
      }
      await db().doc("places/villaggio").set({ name: { ar: "ف", en: "V" }, category: "malls", areaId: "doha", areaName: { ar: "د", en: "D" }, point: new GeoPoint(25, 51) });
      const { id, tripId } = await agree();
      await sendMessageHandler(call("cust", { requestId: id, clientMessageId: randomUUID(), kind: "text", text: "Coffee please" }), NOW);
      await sharePhoneHandler(call("trav", { requestId: id }), NOW);
      await force(id, status);
      const before = await order(id);
      const placesBefore = await places(tripId);
      const old = await db().collection("notifications").get();
      await Promise.all(old.docs.map((d) => d.ref.delete()));
      if (event === "block") await blockUserHandler(call("trav", { requestId: id }), at(5));
      if (event === "suspension") await suspendCustomer();
      if (event === "deletion") await deleteMyAccountHandler(call("cust"));
      if (event === "trip") {
        await db().doc(`trips/${tripId}`).update({ status: "cancelled" });
        await syncTripRequests(tripId);
      }
      if (event === "travelerDeletion") await deleteMyAccountHandler(call("trav"));
      if (event === "tripGone") {
        await db().doc(`trips/${tripId}`).delete();
        await syncTripRequests(tripId);
      }
      const label = `${event} at ${status}`;
      // Who hears about it: never the person who did it, and nothing when the
      // order stays as it is (docs/order-state-machine.md).
      const news = expectedNews(event, status);
      const list = (await db().collection("notifications").get()).docs.map((d) => `${d.get("uid")}:${d.get("type")}`).sort();
      expect([label, list]).toEqual([label, news]);
      const tripEvent = event === "trip" || event === "tripGone";
      const deletion = event === "deletion" || event === "travelerDeletion";
      const tripIsGone = event === "tripGone" || event === "travelerDeletion";
      expect([label, (await db().doc(`trips/${tripId}`).get()).exists]).toEqual([label, !tripIsGone]);
      const after = await order(id);
      const final = isFinalOrder(status);
      const beforePurchase = BEFORE_PURCHASE.includes(status);
      let expected: OrderStatus = status;
      if (beforePurchase) expected = "cancelled";
      else if (deletion && (AFTER_PURCHASE.includes(status) || status === "disputed")) expected = "cancelled";
      else if (!tripEvent && AFTER_PURCHASE.includes(status)) expected = "disputed";
      expect([label, after.status]).toEqual([label, expected]);
      if (final) {
        expect([label, after]).toEqual([label, before]);
        if (!tripIsGone) expect(await places(tripId)).toBe(placesBefore);
      }
      if (!final && (!tripEvent || beforePurchase)) {
        // Nothing private is left for the other person.
        expect([label, after.meetingPoint]).toEqual([label, null]);
        expect((await conv(id)).state).toBe("read_only");
        expect((await db().collection(`conversations/${id}/shared_phones`).get()).size).toBe(0);
      }
      if (tripEvent && !beforePurchase && !final) {
        // "Stay" changes nothing: the two people finish the handover.
        expect([label, after.version, after.meetingPoint]).toEqual([label, before.version, before.meetingPoint]);
        expect((await conv(id)).state).toBe("open");
      }
      // The place comes back exactly when the order is cancelled now.
      if (!tripIsGone) expect([label, placesBefore - (await places(tripId))]).toEqual([label, !final && expected === "cancelled" ? 1 : 0]);
      if (event === "block" || event === "suspension") {
        expect(JSON.stringify([after, await events(id), await requestOf(id)])).not.toMatch(/block|suspen/);
      }
      if (deletion && !final && !beforePurchase) {
        // A problem cannot be hidden by deleting the account.
        const text = HANDED_OVER.includes(status)
          ? JSON.stringify((await secrets(id))?.savedEvidence)
          : JSON.stringify(
              (await db().collection(`disputes/${String(after.dispute.id)}/private`).get()).docs.map((d) => d.data()),
            );
        expect([label, text.includes("Coffee please")]).toEqual([label, true]);
      }
    }
  }, 120_000);

  it("a missed deadline and a block look the same to the other person", async () => {
    const { id: a, tripId } = await agree();
    await buy(a);
    await runOrderLifecycle(at(102));
    const { id: b } = await agree({ customer: "cust2", tripId });
    await buy(b);
    await blockUserHandler(call("trav", { requestId: b }), at(5));
    const view = async (id: string): Promise<unknown> => {
      const o = await order(id);
      const e = (await events(id)).at(-1)!;
      return [o.status, o.closeReason, o.dispute.byRole, o.dispute.reason, o.dispute.fromStatus, e.byRole, e.reason, e.from, e.to];
    };
    expect(await view(a)).toEqual(await view(b));
    const log = await db().collection("audit_log").where("orderId", "==", b).where("to", "==", "disputed").get();
    expect(log.docs[0].data()).toMatchObject({ reason: "blocked", actorUid: "trav" });
  });

  it("a blocked or suspended other person never stops \"I got it\" or a problem report", async () => {
    const { id: a, tripId } = await agree();
    await deliver(a);
    await blockUserHandler(call("cust", { requestId: a }), at(5));
    await confirmReceiptHandler(call("cust", { orderId: a, fromStatus: "delivered" }), at(5));
    await problem(a, "cust", "customer_confirmed", at(6));
    expect((await order(a)).status).toBe("disputed");
    const { id: b } = await agree({ customer: "cust2", tripId });
    await force(b, "delivered");
    await suspend("trav");
    await confirmReceiptHandler(call("cust2", { orderId: b, fromStatus: "delivered" }), at(5));
    expect((await order(b)).status).toBe("customer_confirmed");
    await problem(b, "cust2", "customer_confirmed", at(6));
    expect((await order(b)).status).toBe("disputed");
  });

  it("deleting the account twice keeps the first copy of the messages", async () => {
    const { id } = await agree();
    await sendMessageHandler(call("trav", { requestId: id, clientMessageId: randomUUID(), kind: "text", text: "Wrong item, sorry" }), NOW);
    await deliver(id);
    await deleteMyAccountHandler(call("trav"));
    // A retry of a failed run (or the same token used again).
    await adminAuth().createUser({ uid: "trav", email: "trav@example.com" });
    await db().doc("users/trav").set({ ...profile, displayName: "trav" });
    await deleteMyAccountHandler(call("trav"));
    await problem(id, "cust", "delivered", at(6));
    const evidence = await db().doc(`disputes/${String((await order(id)).dispute.id)}/private/evidence`).get();
    expect(JSON.stringify(evidence.data())).toContain("Wrong item, sorry");
  });

  it("taking a problem back: a repeat answers the same, an old problem is order-changed", async () => {
    const { id } = await agree();
    await buy(id);
    await problem(id, "cust", "item_purchased");
    const disputeId = String((await order(id)).dispute.id);
    const again = (uid: string): Promise<unknown> => withdrawDisputeHandler(call(uid, { orderId: id, disputeId }), at(6));
    await expect(again("cust")).resolves.toEqual({ status: "item_purchased" });
    const { version } = await order(id);
    await expect(again("cust")).resolves.toEqual({ status: "item_purchased" });
    await expectCode(again("trav"), "aborted", "order-changed");
    await problem(id, "trav", "item_purchased", at(7));
    await expectCode(withdrawDisputeHandler(call("trav", { orderId: id, disputeId }), at(7)), "aborted", "order-changed");
    // Nor can an old screen answer, or an admin close, the newer problem.
    await expectCode(
      addDisputeStatementHandler(call("cust", { orderId: id, disputeId, reason: "other" }), at(7)),
      "aborted",
      "order-changed",
    );
    await expectCode(
      resolveDisputeHandler(call("boss", { orderId: id, disputeId, result: "cancelled", note: "Test note" }, { admin: true }), at(7)),
      "aborted",
      "order-changed",
    );
    expect((await order(id)).version).toBe(Number(version) + 1);
  });

  it("no undo while blocked; after unblocking it can be undone, but the chat stays closed", async () => {
    const { id } = await agree();
    await buy(id);
    await problem(id, "trav", "item_purchased");
    const { blockId } = await blockUserHandler(call("cust", { requestId: id }), at(6));
    await expectCode(withdraw("trav", id, at(6)), "failed-precondition", "cannot-withdraw");
    await unblockUserHandler(call("cust", { blockId }), at(6));
    await withdraw("trav", id, at(6));
    expect((await order(id)).status).toBe("item_purchased");
    expect((await conv(id)).state).toBe("read_only");
    await expectCode(
      setMeetingPointHandler(call("cust", { orderId: id, type: "place", placeId: "villaggio" }), at(6)),
      "failed-precondition",
      "meeting-closed",
    );
    await expectCode(sharePhoneHandler(call("cust", { requestId: id }), at(6)), "failed-precondition", "chat-closed");
  });

  it("a deleted traveler with a bought item: the customer can add a side and the admin can close the record", async () => {
    const { id } = await agree();
    await buy(id);
    await deleteMyAccountHandler(call("trav"));
    const o = await order(id);
    expect(o).toMatchObject({ status: "cancelled", closeReason: "account_deleted", dispute: { reason: "account_deleted" } });
    await onProblem(addDisputeStatementHandler, "cust", id, { reason: "not_received", note: "I paid already" }, at(9));
    await onProblem(resolveDisputeHandler, "boss", id, { result: "cancelled", note: "Test note" }, at(10), { admin: true });
    expect(await order(id)).toMatchObject({ status: "cancelled", version: o.version, dispute: null });
    expect((await db().doc(`disputes/${String(o.dispute.id)}`).get()).data()).toMatchObject({ status: "resolved" });
  });

  it("a deleted customer after delivery: their words go, the evidence stays until the order ends, the other still counts", async () => {
    const { id } = await agree();
    await sendMessageHandler(call("trav", { requestId: id, clientMessageId: randomUUID(), kind: "text", text: "See you" }), NOW);
    await deliver(id);
    await deleteMyAccountHandler(call("cust"));
    expect((await secrets(id))?.savedEvidence).toHaveLength(1);
    await problem(id, "trav", "delivered", at(6));
    const disputeId = String((await order(id)).dispute.id);
    expect((await db().doc(`disputes/${disputeId}/private/evidence`).get()).get("messages")).toHaveLength(1);
    await expectCode(withdraw("trav", id, at(7)), "failed-precondition", "cannot-withdraw");
    await onProblem(resolveDisputeHandler, "boss", id, { result: "completed", note: "Test note" }, at(8), { admin: true });
    expect(await completedOrders("trav")).toBe(1);
    expect((await db().doc("users/cust").get()).exists).toBe(false);
    expect(await secrets(id)).toBeUndefined();
  });

  it("the deleted person's own note and statement are cleared", async () => {
    const { id, tripId } = await agree();
    await buy(id);
    await problem(id, "cust", "item_purchased");
    await onProblem(addDisputeStatementHandler, "trav", id, { reason: "other", note: "My side" }, at(6));
    const ref = db().doc(`disputes/${String((await order(id)).dispute.id)}`);
    await deleteMyAccountHandler(call("cust"));
    expect((await ref.get()).data()).toMatchObject({ note: null, status: "open" });
    expect((await ref.collection("private").doc("statement_traveler").get()).get("note")).toBe("My side");
    await deleteMyAccountHandler(call("trav"));
    expect((await ref.collection("private").doc("statement_traveler").get()).get("note")).toBeNull();
    expect((await db().doc(`trips/${tripId}`).get()).exists).toBe(false);
  });
});

// ------------------------------------------------------- limits and chat

describe("limits and chat access", () => {
  it("the daily limits are the ones the owner approved", () => {
    const plan = {
      advanceOrder: 100, cancelOrder: 10, setMeetingPoint: 30, agreeMeetingPoint: 30, createDeliveryCode: 20,
      submitDeliveryCode: 40, confirmReceipt: 20, openDispute: 5, withdrawDispute: 5, addDisputeStatement: 10,
    };
    for (const [key, max] of Object.entries(plan)) {
      expect([key, RATE_LIMITS[key as keyof typeof RATE_LIMITS]]).toEqual([key, { max, windowSeconds: 86400 }]);
    }
  });

  it("a problem note holds 500 characters, not 501; an address 5 to 200", async () => {
    const { id } = await agree({ deliveryMethod: "deliverToCustomer" });
    await buy(id);
    const report = (note: string): Promise<unknown> =>
      openDisputeHandler(call("cust", { orderId: id, fromStatus: "item_purchased", reason: "other", note }), at(5));
    const home = (length: number): Promise<unknown> =>
      setMeetingPointHandler(call("cust", { orderId: id, type: "address", address: "x".repeat(length) }), at(5));
    await expectCode(home(4), "invalid-argument", "invalid-address");
    await expect(home(5)).resolves.toBeDefined();
    await expect(home(200)).resolves.toBeDefined();
    await expectCode(home(201), "invalid-argument", "invalid-address");
    await expectCode(report("x".repeat(501)), "invalid-argument", "invalid-note");
    await expect(report("x".repeat(500))).resolves.toEqual({ status: "disputed" });
  });

  it("each callable has its own daily limit", async () => {
    const { id } = await agree();
    const calls: [keyof typeof RATE_LIMITS, string, Handler, Record<string, unknown>][] = [
      ["advanceOrder", "trav", advanceOrderHandler, { fromStatus: "traveler_accepted", toStatus: "shopping" }],
      ["cancelOrder", "cust", cancelOrderHandler, { fromStatus: "traveler_accepted", reason: "other" }],
      ["setMeetingPoint", "cust", setMeetingPointHandler, { type: "place", placeId: "villaggio" }],
      ["agreeMeetingPoint", "cust", agreeMeetingPointHandler, { version: 1 }],
      ["createDeliveryCode", "cust", createDeliveryCodeHandler, {}],
      ["submitDeliveryCode", "trav", submitDeliveryCodeHandler, { code: "123456" }],
      ["confirmReceipt", "cust", confirmReceiptHandler, { fromStatus: "delivered" }],
      ["openDispute", "cust", openDisputeHandler, { fromStatus: "delivered", reason: "other" }],
      ["withdrawDispute", "cust", withdrawDisputeHandler, { disputeId: "d1" }],
      ["addDisputeStatement", "cust", addDisputeStatementHandler, { disputeId: "d1", reason: "other" }],
    ];
    for (const [key, uid, handler, data] of calls) {
      await db().doc(`rate_limits/${uid}`).set({ [key]: { count: RATE_LIMITS[key].max, startedAt: Timestamp.fromDate(at(3)) } });
      await expectCode(handler(call(uid, { orderId: id, ...data }), at(3)), "resource-exhausted", "rate-limited");
    }
  });

  it("chatAccess: a closed chat stays closed; receipts and numbers need a running order (BLM-T-0073)", () => {
    const request = { status: "quote_accepted", customerId: "c", travelerId: "t", tripId: "x" };
    const open = newConversation("r", request);
    const closed = { ...open, state: "read_only" };
    const none = { open: false, receipt: false, sharePhone: false };
    expect(chatAccess("traveler", request, { status: "shopping" }, open, false)).toEqual({ open: true, receipt: true, sharePhone: true });
    expect(chatAccess("customer", request, { status: "shopping" }, open, false)).toEqual({ open: true, receipt: false, sharePhone: true });
    expect(chatAccess("traveler", request, { status: "shopping" }, closed, false)).toEqual(none);
    expect(chatAccess("traveler", request, { status: "shopping" }, open, true)).toEqual(none);
    expect(chatAccess("traveler", { ...request, status: "submitted" }, undefined, open, false)).toEqual({ open: true, receipt: false, sharePhone: false });
    expect(chatAccess("traveler", request, { status: "completed" }, open, false).receipt).toBe(false);
  });
});

