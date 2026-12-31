/* eslint-disable @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-return --
   Firestore test data is untyped. */
/**
 * Phase 8: reviews, trusted traveler, notifications, push, trip alerts and
 * invites (docs/plans/phase-8-plan.md section 10). Firestore, Auth and
 * Storage emulators. Real handlers make the orders wherever the test is
 * about an event; `completed()` writes one straight for the rating rules.
 */
import { randomUUID } from "node:crypto";

import { GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { beforeEach, describe, expect, it } from "vitest";

import { deleteMyAccountHandler } from "../src/account";
import { blockUserHandler, sendMessageHandler } from "../src/chat";
import { ALERT_LIMITS, DEFAULT_POLICY_VERSIONS, PUSH_LIMITS } from "../src/config";
import { reportContentHandler, reportId, setFavoriteHandler } from "../src/discovery";
import { adminAuth, db } from "../src/firebase";
import { cleanInviteCode } from "../src/invite_code";
import { getInviteCodeHandler } from "../src/invites";
import { PUSH_TEXTS, PushType } from "../src/notification_texts";
import { NOTIFICATION_TYPES, NotificationType, OrderMoveInfo, orderMoveNotifications } from "../src/notify";
import { ORDER_MOVES, ORDER_STATUSES } from "../src/order_moves";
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
import { createProfileHandler } from "../src/profile";
import {
  EmulatorPushSender,
  PushMessage,
  PushSender,
  fcmPayload,
  isNightInQatar,
  prefsFrom,
  pushChatMessage,
  pushNotification,
  registerDeviceHandler,
  routeFor,
  unregisterDeviceHandler,
} from "../src/push";
import { runNotificationCleanup, runReminders, sendTripAlerts, syncAlertFlag } from "../src/reminders";
import {
  acceptOfferHandler,
  cancelRequestHandler,
  createRequestHandler,
  declineRequestHandler,
  makeOfferHandler,
  runRequestLifecycle,
  syncTripRequests,
} from "../src/requests";
import {
  deleteReviewData,
  moderateReviewHandler,
  parseReviewInput,
  runReviewPublishing,
  submitReviewHandler,
  syncReviewSummaries,
} from "../src/reviews";
import { cancelTripHandler, publishTripHandler } from "../src/trips";
import { TrustFacts, evaluateTrust, isTrusted, runDailyTrust, trustOnProfileChange } from "../src/trust";
import { cleanUpSuspended } from "../src/suspension";
import { makeAdmin, suspend } from "./helpers/accounts";

const HOUR = 3600_000;
const DAY = 24 * HOUR;
const NOW = new Date("2027-01-10T09:00:00Z");
const at = (hours: number): Date => new Date(NOW.getTime() + hours * HOUR);
/** Emulator server time is the real clock; the push age check compares it. */
const real = (): Date => new Date();

type Claims = Record<string, unknown>;
function call(uid: string | null, data: unknown = {}, claims: Claims = {}): CallableRequest<unknown> {
  return {
    data,
    auth: uid ? { uid, token: { auth_time: Math.floor(Date.now() / 1000), ...claims } } : undefined,
  } as unknown as CallableRequest<unknown>;
}
async function expectCode(promise: Promise<unknown>, code: string, message?: string): Promise<void> {
  await expect(promise).rejects.toMatchObject(message ? { code, message } : { code });
}
const get = async (path: string): Promise<FirebaseFirestore.DocumentData | undefined> => (await db().doc(path).get()).data();
const all = async (name: string): Promise<(FirebaseFirestore.DocumentData & { id: string })[]> =>
  (await db().collection(name).get()).docs.map((d) => ({ id: d.id, ...d.data() }));

/** The list of one person: types, sorted. */
const inbox = async (uid: string): Promise<string[]> =>
  (await db().collection("notifications").where("uid", "==", uid).get()).docs.map((d) => String(d.get("type"))).sort();
async function clearInbox(): Promise<void> {
  const snap = await db().collection("notifications").get();
  await Promise.all(snap.docs.map((d) => d.ref.delete()));
}

const profile = (name: string, extra: Record<string, unknown> = {}): Record<string, unknown> => ({
  displayName: name,
  photoPath: null,
  city: "doha",
  bio: null,
  verificationLevel: 1,
  ratingAvg: 0,
  ratingCount: 0,
  completedOrders: 0,
  createdAt: Timestamp.fromDate(new Date(NOW.getTime() - 60 * DAY)),
  ...extra,
});

async function clearAll(): Promise<void> {
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  if (!host) throw new Error("Run with the Firebase emulators");
  await fetch(`http://${host}/emulator/v1/projects/demo-bilmarra/databases/(default)/documents`, { method: "DELETE" });
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
}

beforeEach(async () => {
  await clearAll();
  const phones: Record<string, string> = { trav: "+97455500001", cust: "+97455500002", cust2: "+97455500003" };
  for (const [uid, phoneNumber] of Object.entries(phones)) {
    await adminAuth().createUser({ uid, email: `${uid}@example.com`, phoneNumber });
    await db().doc(`users/${uid}`).set(profile(uid));
    await db().doc(`user_private/${uid}`).set({ preferredLanguage: uid === "trav" ? "ar" : "en" });
  }
  await makeAdmin("boss");
  await db().doc("places/villaggio").set({
    name: { ar: "فيلاجيو", en: "Villaggio Mall" },
    category: "malls",
    areaId: "al_rayyan",
    areaName: { ar: "الريان", en: "Al Rayyan" },
    point: new GeoPoint(25.26, 51.44),
  });
});

const publish = async (maxRequests = 3, now = NOW): Promise<string> =>
  (
    await publishTripHandler(
      call("trav", {
        placeId: "villaggio",
        category: "malls",
        departureAt: now.getTime() + 2 * HOUR,
        expectedReturnAt: now.getTime() + 30 * HOUR,
        startAreaId: "doha",
        deliveryMethods: ["meetPublic"],
        capacity: { maxRequests, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 },
        minServiceFeeQar: 10,
        notes: null,
      }),
      now,
    )
  ).tripId;

const ask = async (tripId: string, uid = "cust", now = NOW): Promise<string> =>
  (
    await createRequestHandler(
      call(uid, {
        tripId,
        itemName: "Secret perfume",
        description: null,
        quantity: 1,
        estimatedPriceQar: 40,
        maxBudgetQar: 50,
        suggestedFeeQar: 15,
        productUrl: null,
        brand: null,
        altAllowed: true,
        deliveryMethod: "meetPublic",
        instructions: null,
        allowedItemConfirmed: true,
      }),
      now,
    )
  ).requestId;
const offerOf = async (id: string): Promise<string> => String((await get(`trip_requests/${id}`))!.openOfferId);
const accept = async (id: string, uid: string, now = NOW): Promise<unknown> =>
  acceptOfferHandler(call(uid, { requestId: id, offerId: await offerOf(id), feeQar: 15 }), now);
const agreed = async (): Promise<{ id: string; tripId: string }> => {
  const tripId = await publish();
  const id = await ask(tripId);
  await accept(id, "trav");
  return { id, tripId };
};
const advance = (id: string, fromStatus: string, toStatus: string): Promise<unknown> =>
  advanceOrderHandler(call("trav", { orderId: id, fromStatus, toStatus }), at(3));
const status = async (id: string): Promise<string> => String((await get(`orders/${id}`))!.status);

/** A completed order written straight (rating rules only). */
async function completed(id: string, customerId = "cust", travelerId = "trav", closedAt = NOW): Promise<string> {
  await db().doc(`orders/${id}`).set({
    customerId, travelerId, participantIds: [customerId, travelerId], status: "completed", version: 7,
    closedAt: Timestamp.fromDate(closedAt),
  });
  return id;
}
const stars = (overall: number): Record<string, number> => ({ communication: 5, reliability: 4, timeliness: 3, overall });
const review = (uid: string, orderId: string, overall = 5, now = at(1), text: string | null = null): Promise<{ state: string }> =>
  submitReviewHandler(call(uid, { orderId, scores: stars(overall), text }), now);

// ================================================================ reviews

describe("reviews (D1)", () => {
  it.each(ORDER_STATUSES)("order %s: only a completed order takes reviews", async (s) => {
    await completed("o1");
    await db().doc("orders/o1").update({ status: s });
    for (const uid of ["cust", "trav"]) {
      if (s === "completed") expect(await review(uid, "o1")).toBeTruthy();
      else await expectCode(review(uid, "o1"), "failed-precondition", "not-completed");
    }
    await expectCode(review("cust2", "o1"), "not-found", "order-not-found");
  });

  it("waits for both, tells nobody, then publishes both with averages", async () => {
    await completed("o1");
    expect(await review("cust", "o1", 5)).toEqual({ state: "waiting" });
    expect(await inbox("trav")).toEqual([]);
    expect((await get("users/trav"))!.ratingCount).toBe(0);
    expect(await review("trav", "o1", 4)).toEqual({ state: "published" });
    expect(await get("reviews/o1_customer")).toMatchObject({ state: "published", toUid: "trav", toRole: "traveler" });
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 5, ratingCount: 1 });
    expect(await get("users/cust")).toMatchObject({ customerRatingAvg: 4, customerRatingCount: 1, ratingCount: 0 });
    expect(await inbox("trav")).toEqual(["new_review"]);
    expect(await inbox("cust")).toEqual(["new_review"]);
  });

  it("one review per person, also when sent twice at once", async () => {
    await completed("o1");
    const both = await Promise.allSettled([review("cust", "o1"), review("cust", "o1")]);
    expect(both.filter((r) => r.status === "fulfilled")).toHaveLength(1);
    await expectCode(review("cust", "o1"), "already-exists", "already-reviewed");
  });

  it("both people at the same moment: both published, counted once", async () => {
    await completed("o1");
    await Promise.all([review("cust", "o1", 5), review("trav", "o1", 3)]);
    expect((await all("reviews")).map((r) => r.state)).toEqual(["published", "published"]);
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 5, ratingCount: 1 });
    expect(await get("users/cust")).toMatchObject({ customerRatingAvg: 3, customerRatingCount: 1 });
  });

  it("closes after exactly 7 days; the job then publishes, once", async () => {
    await completed("o1");
    const end = 7 * 24;
    await review("cust", "o1", 4, at(end - 0.01));
    await expectCode(review("trav", "o1", 5, at(end)), "failed-precondition", "review-closed");
    expect(await runReviewPublishing(at(end - 0.01))).toMatchObject({ published: 0 });
    expect(await runReviewPublishing(at(end))).toMatchObject({ published: 1 });
    expect(await runReviewPublishing(at(end + 1))).toMatchObject({ published: 0 });
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 4, ratingCount: 1 });
  });

  it("the job reads every page and skips a broken review", async () => {
    for (let i = 0; i < 5; i++) {
      await completed(`o${i}`, `c${i}`);
      await db().doc(`users/c${i}`).set(profile(`c${i}`));
      await review(`c${i}`, `o${i}`, 4);
    }
    await db().doc("reviews/o0_customer").update({ toUid: "" });
    expect(await runReviewPublishing(at(200), 2)).toEqual({ published: 4, failed: 1 });
    expect(await get("users/trav")).toMatchObject({ ratingCount: 4 });
  });

  it("the same person counts once: the newest review replaces the older (BLM-R-0026)", async () => {
    for (const [i, n] of [5, 5, 2].entries()) {
      await completed(`o${i}`);
      await review("cust", `o${i}`, n, at(i + 1));
      await review("trav", `o${i}`, 5, at(i + 1));
    }
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 2, ratingCount: 1 });
    await completed("p1", "cust2");
    await review("cust2", "p1", 5);
    await review("trav", "p1", 5);
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 3.5, ratingCount: 2 });
    expect(await get("traveler_stats/trav")).toMatchObject({ traveler: { sum: 7, count: 2 } });
  });

  it("hiding brings the older score back; showing again undoes it; admins only", async () => {
    for (const [i, n] of [5, 1].entries()) {
      await completed(`o${i}`);
      await review("cust", `o${i}`, n, at(i + 1));
      await review("trav", `o${i}`, 5, at(i + 1));
    }
    const hide = (hideIt: boolean, id = "o1_customer"): Promise<unknown> =>
      moderateReviewHandler(call("boss", { reviewId: id, hide: hideIt, reason: "offensive" }, { admin: true }), at(5));
    await expectCode(moderateReviewHandler(call("cust2", { reviewId: "o1_customer", hide: true })), "permission-denied", "admin-only");
    await makeAdmin("trav");
    await expectCode(
      moderateReviewHandler(call("trav", { reviewId: "o1_customer", hide: true, reason: "offensive" }, { admin: true })),
      "permission-denied",
      "own-content",
    );
    expect((await get("users/trav"))!.ratingAvg).toBe(1);
    await hide(true);
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 5, ratingCount: 1 });
    await hide(true, "o0_customer");
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 0, ratingCount: 0 });
    await hide(false);
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 1, ratingCount: 1 });
    expect(await all("admin_audit_logs")).toHaveLength(3);
    await completed("w1");
    await review("cust", "w1");
    await expectCode(hide(true, "w1_customer"), "not-found", "review-not-found");
  });

  it("checks the input", () => {
    const ok = { orderId: "o1", scores: stars(5), text: " Nice  person " };
    expect(parseReviewInput(ok).text).toBe("Nice person");
    expect(parseReviewInput({ ...ok, text: "x".repeat(500) }).text).toHaveLength(500);
    for (const bad of [
      { ...ok, scores: { ...stars(5), overall: 0 } },
      { ...ok, scores: { ...stars(5), overall: 6 } },
      { ...ok, scores: { ...stars(5), overall: 4.5 } },
      { ...ok, scores: { overall: 5 } },
      { ...ok, scores: { ...stars(5), extra: 5 } },
      { ...ok, text: "x".repeat(501) },
      { ...ok, text: "Call me 55512345" },
      { ...ok, state: "published" },
    ]) {
      expect(() => parseReviewInput(bad)).toThrow();
    }
  });

  it("a suspended person cannot write; nothing about a deleted person", async () => {
    await completed("o1");
    await suspend("cust");
    await expectCode(review("cust", "o1"), "permission-denied", "account-suspended");
    await db().doc("users/cust").delete();
    await expectCode(review("trav", "o1"), "failed-precondition", "other-unavailable");
  });

  it("a block changes nothing", async () => {
    await completed("o1");
    await db().doc("blocks/trav_cust").set({ uid: "trav", blockedUid: "cust" });
    expect(await review("cust", "o1")).toEqual({ state: "waiting" });
    expect(await review("trav", "o1")).toEqual({ state: "published" });
  });

  it("reports: only published ones, with a copy; waiting looks like missing", async () => {
    await completed("o1");
    await review("cust", "o1", 1, at(1), "Rude words");
    const report = (uid: string, targetId: string): Promise<unknown> =>
      reportContentHandler(call(uid, { targetType: "review", targetId, reason: "offensive", note: null }));
    await expectCode(report("trav", "o1_customer"), "not-found", "target-not-found");
    await expectCode(report("trav", "nothing"), "not-found", "target-not-found");
    await review("trav", "o1", 5);
    await expectCode(report("cust", "o1_customer"), "invalid-argument");
    await report("trav", "o1_customer");
    expect(await get(`reports/${reportId("trav", "review", "o1_customer")}`)).toMatchObject({
      reportedUid: "cust",
      evidence: [{ text: "Rude words", scores: { overall: 1 } }],
    });
  });

  it("a new name is copied to the writer's reviews", async () => {
    await completed("o1");
    await review("cust", "o1");
    await db().doc("users/cust").update({ displayName: "New name" });
    expect(await syncReviewSummaries("cust", { displayName: "cust" }, { displayName: "New name" })).toBe(1);
    expect((await get("reviews/o1_customer"))!.fromSummary.displayName).toBe("New name");
  });
});

// ================================================================== trust

describe("trusted traveler (D2)", () => {
  const good: TrustFacts = {
    suspended: false, level: 1, accountAgeDays: 30, customers: 5, suspendedCustomers: 0,
    scores: [5, 4, 4.5], publicAverage: 4.5, publicCount: 3, openProblem: false,
  };
  it("each condition at its limit and one below", () => {
    expect(isTrusted(false, good)).toBe(true);
    for (const bad of [
      { suspended: true }, { level: 0 }, { accountAgeDays: 29.9 }, { customers: 4 },
      { scores: [5, 5] }, { scores: [5, 4, 4.4] }, { openProblem: true },
    ]) {
      expect(isTrusted(false, { ...good, ...bad })).toBe(false);
    }
  });
  it("keeping it", () => {
    expect(isTrusted(true, { ...good, publicAverage: 4, scores: [], openProblem: true })).toBe(true);
    expect(isTrusted(true, { ...good, publicAverage: 3.99 })).toBe(false);
    expect(isTrusted(true, { ...good, suspended: true })).toBe(false);
    expect(isTrusted(true, { ...good, level: 0 })).toBe(false);
    expect(isTrusted(true, { ...good, customers: 3 })).toBe(true); // deleted accounts
    expect(isTrusted(true, { ...good, customers: 4, suspendedCustomers: 1 })).toBe(false);
  });

  async function deliveries(ids: string[], score = 5): Promise<void> {
    for (const id of ids) {
      await db().doc(`users/${id}`).set(profile(id));
      await db().doc(`trust_pairs/trav_${id}`).set({ travelerId: "trav", customerId: id });
      await completed(`t_${id}`, id);
      await review(id, `t_${id}`, score);
      await review("trav", `t_${id}`, 5);
    }
    await db().doc("users/trav").update({ completedOrders: 9 });
  }

  it("5 verified customers give it once, with an audit entry", async () => {
    await deliveries(["a", "b", "c", "d"]);
    expect(await evaluateTrust("trav", NOW)).toBeNull();
    await deliveries(["e"]);
    expect(await evaluateTrust("trav", NOW)).toBe(true);
    expect(await evaluateTrust("trav", NOW)).toBeNull();
    expect((await all("audit_log")).filter((a) => a.type === "trust")).toMatchObject([{ uid: "trav", to: true }]);
  });

  it("a changed rating gives it at once, a suspension takes it; a new name does nothing", async () => {
    await deliveries(["a", "b", "c", "d", "e"]);
    const now = (await get("users/trav"))!;
    await trustOnProfileChange("trav", { ...now, displayName: "Old" }, now, NOW);
    expect((await get("users/trav"))!.isTrustedTraveler).toBeUndefined();
    await trustOnProfileChange("trav", { ...now, ratingCount: 4 }, now, NOW);
    expect((await get("users/trav"))!.isTrustedTraveler).toBe(true);
    await suspend("trav");
    await evaluateTrust("trav", NOW);
    expect((await get("users/trav"))!.isTrustedTraveler).toBe(false);
  });

  it("email-only, suspended and deleted customers do not count", async () => {
    await deliveries(["a", "b", "c", "d", "e"]);
    await db().doc("users/a").update({ verificationLevel: 0 });
    expect(await evaluateTrust("trav", NOW)).toBeNull();
    await db().doc("users/a").update({ verificationLevel: 1 });
    await suspend("a");
    expect(await evaluateTrust("trav", NOW)).toBeNull();
    await db().doc("users/a").delete();
    expect(await evaluateTrust("trav", NOW)).toBeNull();
  });

  it("a person's open problem delays it; a system hold does not", async () => {
    await deliveries(["a", "b", "c", "d", "e"]);
    const hold = db().doc("orders/hold");
    await hold.set({ travelerId: "trav", customerId: "x", status: "disputed", dispute: { byRole: "customer" } });
    expect(await evaluateTrust("trav", NOW)).toBeNull();
    await hold.update({ dispute: { byRole: "system" } });
    expect(await evaluateTrust("trav", NOW)).toBe(true);
  });

  it("the daily job removes it when a customer is suspended", async () => {
    await deliveries(["a", "b", "c", "d", "e"]);
    expect(await runDailyTrust(NOW, 2)).toMatchObject({ changed: 1, failed: 0 });
    await suspend("a");
    expect(await runDailyTrust(NOW)).toMatchObject({ changed: 1 });
    expect((await get("users/trav"))!.isTrustedTraveler).toBe(false);
  });

  it("completing an order counts the pair, once per customer", async () => {
    for (let i = 0; i < 2; i++) {
      const { id } = await agreed();
      await advance(id, "traveler_accepted", "item_purchased");
      await confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "item_purchased" }), at(4));
      await runOrderLifecycle(at(29));
      expect(await status(id)).toBe("completed");
    }
    expect((await all("trust_pairs")).map((p) => p.id)).toEqual(["trav_cust"]);
  });
});

// =========================================================== notifications

describe("list entries: the right person, the right type", () => {
  it("request, offer, accept by each side", async () => {
    const tripId = await publish();
    const id = await ask(tripId);
    expect(await inbox("trav")).toEqual(["new_request"]);
    await makeOfferHandler(call("trav", { requestId: id, feeQar: 15, replacesOfferId: await offerOf(id) }), NOW);
    expect(await inbox("cust")).toEqual(["new_offer"]);
    await clearInbox();
    await accept(id, "cust");
    expect(await inbox("trav")).toEqual(["confirm_order"]);
    expect(await inbox("cust")).toEqual([]);
    const [entry] = await all("notifications");
    expect(entry.params).toEqual({ requestId: id, deadlineAt: at(12).getTime() });
    await advanceOrderHandler(call("trav", { orderId: id, fromStatus: "quote_accepted", toStatus: "traveler_accepted" }), at(1));
    expect(await inbox("cust")).toEqual(["order_confirmed"]);
  });

  it("decline, cancel, offer expiry", async () => {
    const tripId = await publish();
    const a = await ask(tripId);
    await clearInbox();
    await declineRequestHandler(call("trav", { requestId: a, reason: "too_far" }), NOW);
    expect(await inbox("cust")).toEqual(["request_rejected"]);
    const b = await ask(tripId, "cust2");
    await clearInbox();
    await cancelRequestHandler(call("cust2", { requestId: b }), NOW);
    expect(await inbox("trav")).toEqual(["request_closed"]);
    expect(await inbox("cust2")).toEqual([]);
    await ask(tripId, "cust2");
    await clearInbox();
    await runRequestLifecycle(at(25));
    expect(await inbox("trav")).toEqual(["request_expired"]);
    expect(await inbox("cust2")).toEqual(["request_expired"]);
  });

  it("a full trip tells the others; a cancelled trip tells only customers", async () => {
    const tripId = await publish(1);
    const a = await ask(tripId);
    await ask(tripId, "cust2");
    await clearInbox();
    await accept(a, "trav");
    expect(await inbox("cust")).toEqual(["offer_accepted"]);
    expect(await inbox("cust2")).toEqual(["request_rejected"]);
    await clearInbox();
    await cancelTripHandler(call("trav", { tripId }), at(1));
    await syncTripRequests(tripId);
    expect(await inbox("cust")).toEqual(["request_closed"]);
    expect(await inbox("trav")).toEqual([]);
  });

  it("the whole order, step by step", async () => {
    const { id } = await agreed();
    const step = async (work: Promise<unknown>, cust: string[], trav: string[]): Promise<void> => {
      await clearInbox();
      await work;
      expect(await inbox("cust")).toEqual(cust);
      expect(await inbox("trav")).toEqual(trav);
    };
    await step(advance(id, "traveler_accepted", "shopping"), [], []);
    await step(advance(id, "shopping", "item_purchased"), ["item_purchased"], []);
    await step(
      setMeetingPointHandler(call("cust", { orderId: id, type: "place", placeId: "villaggio" }), at(3)),
      [],
      ["meeting_suggested"],
    );
    await step(agreeMeetingPointHandler(call("trav", { orderId: id, version: 1 }), at(3)), ["meeting_agreed"], []);
    await step(advance(id, "item_purchased", "ready_for_handover"), ["traveler_arriving"], []);
    const { code } = await createDeliveryCodeHandler(call("cust", { orderId: id }), at(4));
    await step(submitDeliveryCodeHandler(call("trav", { orderId: id, code }), at(4)), ["delivered"], []);
    await step(
      confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "delivered" }), at(5)),
      [],
      ["customer_confirmed"],
    );
    await step(runOrderLifecycle(at(29)), ["leave_review"], ["leave_review"]);
    await step(runOrderLifecycle(at(30)), [], []);
  });

  it("problems: opened, answered, taken back, decided", async () => {
    const { id } = await agreed();
    await advance(id, "traveler_accepted", "item_purchased");
    const open = (): Promise<unknown> =>
      openDisputeHandler(call("cust", { orderId: id, fromStatus: "item_purchased", reason: "no_show", note: null }), at(4));
    const disputeId = async (): Promise<string> => String((await get(`orders/${id}`))!.dispute.id);
    await clearInbox();
    await open();
    expect(await inbox("trav")).toEqual(["problem_opened"]);
    await clearInbox();
    await withdrawDisputeHandler(call("cust", { orderId: id, disputeId: await disputeId() }), at(4));
    expect(await inbox("trav")).toEqual(["problem_update"]);
    await open();
    await clearInbox();
    await addDisputeStatementHandler(
      call("trav", { orderId: id, disputeId: await disputeId(), reason: "other", note: null }),
      at(5),
    );
    expect(await inbox("cust")).toEqual(["problem_update"]);
    await clearInbox();
    await resolveDisputeHandler(
      call("boss", { orderId: id, disputeId: await disputeId(), result: "completed", note: "Test note" }, { admin: true }),
      at(6),
    );
    expect(await inbox("cust")).toEqual(["leave_review", "problem_update"]);
    expect(await inbox("trav")).toEqual(["leave_review", "problem_update"]);
  });

  it.each(["customer", "traveler"] as const)("a problem after \"I got it\", taken back by the %s", async (who) => {
    const { id } = await agreed();
    await advance(id, "traveler_accepted", "item_purchased");
    await confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "item_purchased" }), at(4));
    const [me, other] = who === "customer" ? ["cust", "trav"] : ["trav", "cust"];
    await openDisputeHandler(call(me, { orderId: id, fromStatus: "customer_confirmed", reason: "other", note: null }), at(5));
    const disputeId = String((await get(`orders/${id}`))!.dispute.id);
    await clearInbox();
    await withdrawDisputeHandler(call(me, { orderId: id, disputeId }), at(5));
    expect(await status(id)).toBe("customer_confirmed");
    expect(await inbox(me)).toEqual([]);
    expect(await inbox(other)).toEqual(["problem_update"]);
  });

  it("a missed time limit tells both: ended before the purchase, on hold after it", async () => {
    const { id: a } = await agreed();
    await clearInbox();
    await runOrderLifecycle(at(24 * 10));
    expect(await status(a)).toBe("expired");
    expect([await inbox("cust"), await inbox("trav")]).toEqual([["order_expired"], ["order_expired"]]);
    const { id: b } = await agreed();
    await advance(b, "traveler_accepted", "item_purchased");
    await clearInbox();
    await runOrderLifecycle(at(24 * 10));
    expect(await status(b)).toBe("disputed");
    expect([await inbox("cust"), await inbox("trav")]).toEqual([["order_on_hold"], ["order_on_hold"]]);
  });

  it("a block after the purchase: only the other person, and it looks like a missed limit", async () => {
    const held = async (work: (id: string) => Promise<unknown>): Promise<unknown> => {
      const { id } = await agreed();
      await advance(id, "traveler_accepted", "item_purchased");
      await clearInbox();
      await work(id);
      const mine = (await all("notifications")).filter((n) => n.uid === "cust");
      expect(mine).toHaveLength(1);
      return { ...mine[0], id: null, createdAt: null, params: Object.keys(mine[0].params as object) };
    };
    const late = await held(() => runOrderLifecycle(at(24 * 10)));
    const block = await held((id) => blockUserHandler(call("trav", { requestId: id }), at(5)));
    expect(await inbox("trav")).toEqual([]);
    expect(block).toEqual(late);
    expect(block).toMatchObject({ type: "order_on_hold" });
  });

  it("an admin cancels the order: both hear it", async () => {
    const { id } = await agreed();
    await advance(id, "traveler_accepted", "item_purchased");
    await openDisputeHandler(call("cust", { orderId: id, fromStatus: "item_purchased", reason: "no_show", note: null }), at(4));
    const disputeId = String((await get(`orders/${id}`))!.dispute.id);
    await clearInbox();
    await resolveDisputeHandler(call("boss", { orderId: id, disputeId, result: "cancelled", note: "Test note" }, { admin: true }), at(6));
    expect([await inbox("cust"), await inbox("trav")]).toEqual([["problem_update"], ["problem_update"]]);
  });

  it("nobody is asked to review a person who deleted the account", async () => {
    const { id } = await agreed();
    await advance(id, "traveler_accepted", "item_purchased");
    await confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "item_purchased" }), at(4));
    await db().doc("users/cust").delete();
    await clearInbox();
    await runOrderLifecycle(at(29));
    expect(await status(id)).toBe("completed");
    expect(await all("notifications")).toEqual([]);
  });

  it("a block and a cancel of an open request look the same too", async () => {
    const entry = async (work: (id: string) => Promise<unknown>): Promise<unknown> => {
      const id = await ask(await publish());
      await clearInbox();
      await work(id);
      const list = await all("notifications");
      expect(list).toHaveLength(1);
      return { ...list[0], id: null, createdAt: null, params: Object.keys(list[0].params as object) };
    };
    const cancel = await entry((id) => cancelRequestHandler(call("cust", { requestId: id }), at(1)));
    const block = await entry((id) => blockUserHandler(call("cust", { requestId: id }), at(1)));
    expect(block).toEqual(cancel);
  });

  it("a block and a normal cancel look the same to the other person", async () => {
    const entry = async (work: (id: string) => Promise<unknown>): Promise<unknown> => {
      const { id } = await agreed();
      await clearInbox();
      await work(id);
      expect(await inbox("trav")).toEqual([]);
      const list = await all("notifications");
      expect(list).toHaveLength(1);
      return { ...list[0], id: null, createdAt: null, params: Object.keys(list[0].params as object) };
    };
    const normal = await entry((id) =>
      cancelOrderHandler(call("trav", { orderId: id, fromStatus: "traveler_accepted", reason: "other" }), at(1)),
    );
    const block = await entry((id) => blockUserHandler(call("trav", { requestId: id }), at(1)));
    expect(block).toEqual(normal);
  });

  it("a block after the handover sends nothing", async () => {
    const { id } = await agreed();
    await advance(id, "traveler_accepted", "item_purchased");
    await confirmReceiptHandler(call("cust", { orderId: id, fromStatus: "item_purchased" }), at(4));
    await clearInbox();
    await blockUserHandler(call("trav", { requestId: id }), at(5));
    expect(await all("notifications")).toEqual([]);
  });

  it("suspension: the other person sees the neutral entry", async () => {
    await agreed();
    await clearInbox();
    await suspend("trav");
    await cleanUpSuspended("trav");
    expect(await inbox("cust")).toEqual(["request_closed"]);
  });

  it("entries hold only ids and times", async () => {
    const { id } = await agreed();
    await advance(id, "traveler_accepted", "item_purchased");
    for (const n of await all("notifications")) {
      expect(Object.keys(n).sort()).toEqual(["createdAt", "group", "id", "params", "readAt", "type", "uid"]);
      expect(Object.keys(n.params as object).every((k) => ["requestId", "tripId", "deadlineAt"].includes(k))).toBe(true);
      expect(JSON.stringify(n)).not.toContain("perfume");
    }
  });

  it("every order move gives at most one entry of a type per person", () => {
    for (const move of ORDER_MOVES) {
      for (const from of move.from) {
        // M16 goes back to the status before the problem.
        const targets = move.to.flatMap((to) =>
          (to as string) === "previous" ? ["item_purchased", "ready_for_handover", "delivered", "customer_confirmed"] : [to],
        );
        for (const to of targets) {
          for (const byRole of move.who) {
            const withdrawn = move.id === "M16";
            const list = orderMoveNotifications({ from, to, byRole, actorRole: null, withdrawn } as OrderMoveInfo);
            if (withdrawn) expect(list.map((n) => n.type)).toEqual(["problem_update"]);
            const keys = list.map((n) => `${n.role}_${n.type}`);
            expect(new Set(keys).size).toBe(keys.length);
            // A person who acts is never told about their own step.
            if (byRole === "customer" || byRole === "traveler") {
              expect(list.filter((n) => n.role === byRole), `${move.id} ${from} ${to}`).toEqual([]);
            }
          }
        }
      }
    }
  });
});

// =================================================================== push

class FakeSender implements PushSender {
  sent: { message: PushMessage; ids: string[] }[] = [];
  gone: string[] = [];
  send(message: PushMessage, ids: string[]): Promise<string[]> {
    this.sent.push({ message, ids });
    return Promise.resolve(this.gone.filter((g) => ids.includes(g)));
  }
}
const PHONE = "phone-one-abcdefghijk";
const PHONE2 = "phone-two-abcdefghijk";
const register = (uid: string, installationId = PHONE, now = real()): Promise<unknown> =>
  registerDeviceHandler(call(uid, { installationId, platform: "android" }), now);

describe("push", () => {
  let sender: FakeSender;
  beforeEach(() => {
    process.env.FUNCTIONS_EMULATOR = "true";
    sender = new FakeSender();
  });
  const entry = async (id: string, uid: string, type: NotificationType = "new_request"): Promise<void> => {
    await db().doc(`notifications/${id}`).set({
      uid, type, group: NOTIFICATION_TYPES[type], params: { requestId: "r1" }, readAt: null, createdAt: Timestamp.now(),
    });
  };

  it("every type has Arabic and English texts without private data", () => {
    const types = [...Object.keys(NOTIFICATION_TYPES), "new_message"] as PushType[];
    expect(Object.keys(PUSH_TEXTS).sort()).toEqual([...types].sort());
    for (const type of types) {
      for (const lang of ["ar", "en"] as const) {
        const { title, body } = PUSH_TEXTS[type][lang];
        expect(title.length).toBeGreaterThan(0);
        expect(body.length).toBeGreaterThan(0);
        expect(/[\u0600-\u06ff]/.test(title + body)).toBe(lang === "ar");
        expect(title + body).not.toMatch(/[{}$]|\d{3,}/);
      }
    }
  });

  it("uses the person's language, all their phones, and sends once", async () => {
    await register("trav");
    await register("trav", PHONE2);
    await entry("n1", "trav");
    expect(await pushNotification("n1", sender, real())).toBe(true);
    expect(await pushNotification("n1", sender, real())).toBe(false);
    expect(sender.sent).toHaveLength(1);
    expect(sender.sent[0].message).toMatchObject({ title: "طلب جديد", route: "/orders/requests/r1", language: "ar" });
    expect(sender.sent[0].ids.sort()).toEqual([PHONE, PHONE2]);
  });

  it("switch off, suspended, too old: nothing; deleted: the entry goes too", async () => {
    await register("cust");
    await db().doc("user_private/cust").update({
      notificationPrefs: { orders: false, messages: true, reviews: true, tripAlerts: false },
    });
    await entry("off", "cust");
    expect(await pushNotification("off", sender, real())).toBe(false);
    await entry("on", "cust", "new_review");
    expect(await pushNotification("on", sender, real())).toBe(true);
    await entry("old", "cust", "new_review");
    expect(await pushNotification("old", sender, new Date(Date.now() + 61 * 60_000))).toBe(false);
    await suspend("cust");
    await entry("susp", "cust", "new_review");
    expect(await pushNotification("susp", sender, real())).toBe(false);
    await db().doc("users/cust").delete();
    await entry("gone", "cust", "new_review");
    expect(await pushNotification("gone", sender, real())).toBe(false);
    expect(await get("notifications/gone")).toBeUndefined();
    expect(sender.sent).toHaveLength(1);
  });

  it("a phone Firebase no longer knows is removed", async () => {
    await register("cust");
    await register("cust", PHONE2);
    sender.gone = [PHONE];
    await entry("n1", "cust");
    await pushNotification("n1", sender, real());
    expect((await all("push_devices")).map((d) => d.installationId)).toEqual([PHONE2]);
  });

  it("chat: push only, no list entry, chat_state untouched", async () => {
    const id = await ask(await publish());
    await clearInbox();
    const send = async (uid: string): Promise<string> =>
      (
        await sendMessageHandler(
          call(uid, { requestId: id, clientMessageId: randomUUID(), kind: "text", text: "secret words" }),
          NOW,
        )
      ).messageId;
    const push = async (messageId: string): Promise<boolean> =>
      pushChatMessage(id, messageId, await get(`conversations/${id}/messages/${messageId}`), sender, real());
    const first = await send("cust");
    const before = await get("chat_state/trav");
    expect(await push(first)).toBe(true);
    expect(await push(first)).toBe(false);
    expect(await get("chat_state/trav")).toEqual(before);
    expect(await all("notifications")).toEqual([]);
    expect(sender.sent[0].message).toMatchObject({ uid: "trav", tag: `chat_${id}`, route: `/orders/requests/${id}/chat` });
    expect(JSON.stringify(sender.sent)).not.toContain("secret");
    const second = await send("trav");
    await db().doc("blocks/cust_trav").set({ uid: "cust", blockedUid: "trav" });
    expect(await push(second)).toBe(false);
    await db().doc("blocks/cust_trav").delete();
    await db().doc(`conversations/${id}`).update({ state: "read_only" });
    expect(await push(second)).toBe(false);
  });

  it("the emulator sender writes a labelled test message", async () => {
    await entry("n1", "cust");
    await pushNotification("n1", new EmulatorPushSender(), real());
    const [log] = await all("push_log");
    expect(log).toMatchObject({ uid: "cust", title: "New request", phones: 0 });
    expect(log.label).toContain("TEST ONLY");
  });

  it("the message for Firebase", () => {
    const m: PushMessage = {
      uid: "u", type: "new_request", language: "en", title: "T", body: "B", route: "/orders/requests/r1", tag: "order_r1",
    };
    expect(fcmPayload(m, PHONE)).toEqual({
      fid: PHONE,
      notification: { title: "T", body: "B" },
      data: { type: "new_request", route: "/orders/requests/r1" },
      android: { priority: "high", notification: { tag: "order_r1", channelId: "bilmarra_updates" } },
      apns: { headers: { "apns-collapse-id": "order_r1" }, payload: { aps: { sound: "default" } } },
    });
  });

  it("routes", () => {
    expect(routeFor("leave_review", { requestId: "r" })).toBe("/orders/requests/r/review");
    expect(routeFor("trip_alert", { tripId: "t" })).toBe("/trips/t");
    expect(routeFor("friend_joined", {})).toBe("/profile/invite");
  });

  it("one phone, one account; only the owner removes it; the id stays secret", async () => {
    await register("cust");
    await register("trav"); // another account signs in on the same phone
    expect(await all("push_devices")).toMatchObject([{ uid: "trav" }]);
    await unregisterDeviceHandler(call("cust", { installationId: PHONE }));
    expect(await all("push_devices")).toHaveLength(1);
    await unregisterDeviceHandler(call("trav", { installationId: PHONE }));
    expect(await all("push_devices")).toHaveLength(0);
    const audit = (await all("audit_log")).filter((a) => a.type === "push_device");
    expect(audit).toHaveLength(1);
    expect(JSON.stringify(audit)).not.toContain(PHONE);
  });

  it("at most 10 phones: the oldest goes", async () => {
    for (let i = 0; i <= PUSH_LIMITS.maxPhones; i++) await register("cust", `phone-number-${i}-abcdef`, at(i));
    const ids = (await all("push_devices")).map((d) => d.installationId);
    expect(ids).toHaveLength(PUSH_LIMITS.maxPhones);
    expect(ids).not.toContain("phone-number-0-abcdef");
  });

  it("refuses bad device input and people without a profile", async () => {
    await expectCode(registerDeviceHandler(call("cust", { installationId: "x", platform: "android" })), "invalid-argument");
    await expectCode(registerDeviceHandler(call("cust", { installationId: PHONE, platform: "web" })), "invalid-argument");
    await expectCode(registerDeviceHandler(call("cust", { installationId: PHONE, platform: "ios", uid: "trav" })), "invalid-argument");
    await expectCode(register("nobody"), "failed-precondition");
    await expectCode(registerDeviceHandler(call(null, { installationId: PHONE, platform: "ios" })), "unauthenticated");
  });
});

// =================================================== reminders and alerts

describe("reminders", () => {
  it("an order: 2 hours before, once, to the person who acts", async () => {
    const id = await ask(await publish());
    await makeOfferHandler(call("trav", { requestId: id, feeQar: 15, replacesOfferId: await offerOf(id) }), NOW);
    await accept(id, "cust");
    // The emulator stamps createdAt with the real clock: use the test clock.
    await db().doc(`orders/${id}`).update({ createdAt: Timestamp.fromDate(NOW) });
    await db().collection("trips").get().then((s) => Promise.all(s.docs.map((d) => d.ref.update({ status: "active" }))));
    await clearInbox();
    expect(await runReminders(at(9.9))).toMatchObject({ orders: 0 });
    expect(await runReminders(at(10))).toMatchObject({ orders: 1 });
    expect(await runReminders(at(11))).toMatchObject({ orders: 0 });
    expect(await inbox("trav")).toEqual(["order_reminder"]);
    expect(await inbox("cust")).toEqual([]);
  });

  it.each([
    ["traveler_accepted", ["trav"]],
    ["shopping", ["trav"]],
    ["item_purchased", ["trav"]],
    ["ready_for_handover", ["cust", "trav"]],
    ["delivered", []],
    ["customer_confirmed", []],
    ["disputed", []],
  ])("%s reminds %j", async (s, who) => {
    await db().doc("orders/o1").set({
      customerId: "cust", travelerId: "trav", status: s, deadlineAt: Timestamp.fromDate(at(1)), createdAt: Timestamp.fromDate(at(-50)),
    });
    await runReminders(NOW);
    expect((await all("notifications")).map((n) => String(n.uid)).sort()).toEqual(who);
  });

  it("a short window gets no reminder", async () => {
    await db().doc("orders/o1").set({
      customerId: "cust", travelerId: "trav", status: "quote_accepted",
      deadlineAt: Timestamp.fromDate(at(2)), createdAt: Timestamp.fromDate(NOW),
    });
    expect(await runReminders(at(0.5))).toMatchObject({ orders: 0 });
  });

  it("an open offer reminds the person who must answer", async () => {
    const id = await ask(await publish());
    const offer = await offerOf(id);
    await db().doc(`trip_requests/${id}/offers/${offer}`).update({ createdAt: Timestamp.fromDate(NOW) });
    await clearInbox();
    expect(await runReminders(at(22.5))).toMatchObject({ offers: 1 });
    expect(await runReminders(at(22.7))).toMatchObject({ offers: 0 });
    expect(await inbox("trav")).toEqual(["offer_reminder"]);
  });

  it("trip starting: the traveler and customers with an order, once", async () => {
    await agreed();
    await clearInbox();
    expect(await runReminders(at(0.9))).toMatchObject({ trips: 0 });
    expect(await runReminders(at(1))).toMatchObject({ trips: 2 });
    expect(await runReminders(at(1.5))).toMatchObject({ trips: 0 });
    expect(await inbox("trav")).toEqual(["trip_starting"]);
    expect(await inbox("cust")).toEqual(["trip_starting"]);
  });

  it("reads every page and skips a broken order", async () => {
    for (let i = 0; i < 5; i++) {
      await db().doc(`orders/o${i}`).set({
        customerId: "cust", travelerId: "trav", status: "shopping",
        deadlineAt: Timestamp.fromDate(at(1 + i / 10)), createdAt: Timestamp.fromDate(at(-50)),
      });
    }
    // A slash in an id makes the read of the offer fail.
    for (const [id, openOfferId] of [["r0", "a/b"], ["r1", "good"]]) {
      await db().doc(`trip_requests/${id}`).set({
        customerId: "cust", travelerId: "trav", status: "negotiating", openOfferId, openOfferBy: "customer",
        openOfferExpiresAt: Timestamp.fromDate(at(1)),
      });
    }
    expect(await runReminders(NOW, 2)).toMatchObject({ orders: 5, offers: 1, failed: 1 });
    expect(await inbox("trav")).toEqual(["offer_reminder", ...Array.from({ length: 5 }, () => "order_reminder")]);
  });

  it("clean-up: old entries, phones and claims go, new ones stay", async () => {
    const old = Timestamp.fromDate(new Date(NOW.getTime() - 61 * DAY));
    const fresh = Timestamp.fromDate(NOW);
    for (const [col, field] of [["notifications", "createdAt"], ["push_devices", "seenAt"], ["push_claims", "at"]]) {
      await db().doc(`${col}/old`).set({ [field]: old });
      await db().doc(`${col}/new`).set({ [field]: fresh });
    }
    expect(await runNotificationCleanup(NOW)).toBe(3);
    for (const col of ["notifications", "push_devices", "push_claims"]) {
      expect((await all(col)).map((d) => d.id)).toEqual(["new"]);
    }
  });
});

describe("trip alerts (22-C)", () => {
  const on = { orders: true, messages: true, reviews: true, tripAlerts: true };
  const save = (uid: string): Promise<unknown> =>
    setFavoriteHandler(call(uid, { type: "destination", targetId: "villaggio", saved: true }));

  it("off at the start; the switch is copied to saved places", async () => {
    await save("cust");
    expect(await sendTripAlerts(await publish(), NOW)).toBe(0);
    await db().doc("user_private/cust").update({ notificationPrefs: on });
    expect(await syncAlertFlag("cust", {}, { notificationPrefs: on })).toBe(1);
    expect(await sendTripAlerts(await publish(), NOW)).toBe(1);
    // The daily job removes the row 30 days after this (Phase 10).
    expect((await db().doc("alert_counts/cust").get()).get("updatedAt")).toBeInstanceOf(Timestamp);
    expect(await inbox("cust")).toEqual(["trip_alert"]);
    await db().doc("user_private/cust2").update({ notificationPrefs: on });
    await save("cust2");
    expect((await get("favorites/cust2_destination_villaggio"))!.alerts).toBe(true);
  });

  it("once a day per place, never twice for a trip, never to the traveler or after a block", async () => {
    for (const uid of ["cust", "cust2", "trav"]) {
      await db().doc(`user_private/${uid}`).update({ notificationPrefs: on });
      await save(uid);
    }
    await db().doc("blocks/cust2_trav").set({ uid: "cust2", blockedUid: "trav" });
    const trip = await publish();
    expect(await sendTripAlerts(trip, NOW)).toBe(1);
    expect(await sendTripAlerts(trip, NOW)).toBe(0);
    expect(await sendTripAlerts(await publish(), at(2))).toBe(0);
    expect(await sendTripAlerts(await publish(), at(24))).toBe(1);
    expect(await inbox("cust")).toEqual(["trip_alert", "trip_alert"]);
    expect(await inbox("trav")).toEqual([]);
    expect(await inbox("cust2")).toEqual([]);
  });

  it("at most 5 a day per person", async () => {
    await db().doc("user_private/cust").update({ notificationPrefs: on });
    await save("cust");
    await db().doc("alert_counts/cust").set({
      day: "2027-01-10",
      places: Array.from({ length: ALERT_LIMITS.perDay }, (_, i) => `p${i}`),
    });
    expect(await sendTripAlerts(await publish(), NOW)).toBe(0);
  });

  it("at most a fixed number of people per trip", async () => {
    for (const uid of ["cust", "cust2"]) {
      await db().doc(`user_private/${uid}`).update({ notificationPrefs: on });
      await save(uid);
    }
    expect(await sendTripAlerts(await publish(), NOW, 1)).toBe(1);
  });

  it("at night an alert stays in the list without a push", async () => {
    process.env.FUNCTIONS_EMULATOR = "true";
    await db().doc("user_private/cust").update({ notificationPrefs: on });
    const sender = new FakeSender();
    for (const [id, when] of [["night", "2027-01-10T20:00:00Z"], ["noon", "2027-01-10T09:00:00Z"]]) {
      await db().doc(`notifications/${id}`).set({
        uid: "cust", type: "trip_alert", group: "tripAlerts", params: { tripId: "t" }, readAt: null,
        createdAt: Timestamp.fromDate(new Date(when)),
      });
      expect(await pushNotification(id, sender, new Date(when))).toBe(id === "noon");
      expect(await get(`notifications/${id}`)).toBeDefined();
    }
    expect(sender.sent).toHaveLength(1);
  });

  it("no push at night in Qatar (22:00 to 08:00)", () => {
    expect(isNightInQatar(new Date("2027-01-10T18:59:00Z"))).toBe(false);
    expect(isNightInQatar(new Date("2027-01-10T19:00:00Z"))).toBe(true);
    expect(isNightInQatar(new Date("2027-01-10T04:59:00Z"))).toBe(true);
    expect(isNightInQatar(new Date("2027-01-10T05:00:00Z"))).toBe(false);
  });

  it("switches: defaults and broken values", () => {
    expect(prefsFrom(undefined)).toEqual({ orders: true, messages: true, reviews: true, tripAlerts: false });
    expect(prefsFrom({ orders: "no", messages: false })).toMatchObject({ orders: true, messages: false });
  });
});

// ================================================================ invites

describe("invites (D5)", () => {
  const join = async (uid: string, inviteCode?: unknown): Promise<Record<string, unknown>> => {
    await adminAuth().createUser({ uid, email: `${uid}@example.com` });
    return createProfileHandler(
      call(uid, {
        displayName: "New person", city: "doha", preferredLanguage: "en", bio: null, ageConfirmed18: true,
        acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS, ...(inviteCode === undefined ? {} : { inviteCode }),
      }),
    );
  };

  it("one code per person; a friend is counted, never named", async () => {
    const { code } = await getInviteCodeHandler(call("cust"));
    expect(code).toMatch(/^[A-Z2-9]{8}$/);
    expect(await getInviteCodeHandler(call("cust"))).toEqual({ code, joined: 0 });
    expect(await join("new1", ` ${code.slice(0, 4).toLowerCase()}-${code.slice(4)} `)).toMatchObject({ inviteAccepted: true });
    expect(await getInviteCodeHandler(call("cust"))).toEqual({ code, joined: 1 });
    const [entry] = await all("notifications");
    expect(entry).toMatchObject({ uid: "cust", type: "friend_joined", params: {} });
    expect(JSON.stringify(entry)).not.toContain("new1");
  });

  it("a wrong, missing or switched off code never stops the profile", async () => {
    expect(await join("n1")).toEqual({ verificationLevel: 0 });
    expect(await join("n2", "ZZZZZZZZ")).toMatchObject({ inviteAccepted: false });
    expect(await join("n3", 12)).toEqual({ verificationLevel: 0 });
    const { code } = await getInviteCodeHandler(call("cust"));
    await db().doc("app_settings/public").set({ referralEnabled: false }, { merge: true });
    expect(await join("n4", code)).toMatchObject({ inviteAccepted: false });
    await expectCode(getInviteCodeHandler(call("cust")), "failed-precondition", "invites-off");
    expect(await all("referrals")).toEqual([]);
  });

  it("cleans typed codes", () => {
    expect(cleanInviteCode("abcd-efgh")).toBe("ABCDEFGH");
    expect(cleanInviteCode("ABCDEFG0")).toBeNull();
    expect(cleanInviteCode("short")).toBeNull();
  });
});

// ======================================================= account deletion

describe("account deletion (plan section 8 table)", () => {
  it("the job never publishes a review whose writer is gone; a late vote gets the same random id", async () => {
    await completed("w1");
    await review("cust", "w1");
    await db().doc("users/cust").delete();
    expect(await runReviewPublishing(at(24 * 8))).toMatchObject({ published: 0, failed: 0 });
    expect(await all("reviews")).toEqual([]);

    // Two published reviews of one pair; the vote has no id yet.
    await db().doc("users/cust2").set(profile("cust2"));
    for (const [i, o] of ["p1", "p2"].entries()) {
      await completed(o, "cust2");
      await review("cust2", o, 4 + i, at(i + 1));
      await review("trav", o, 5, at(i + 1));
    }
    await db().doc("users/cust2").delete();
    await deleteReviewData("cust2");
    const ids = (await all("reviews")).map((r) => String(r.fromUid));
    const votes = await all("rating_votes");
    expect(new Set([...ids, ...votes.map((v) => String(v.fromUid))]).size).toBe(1);
    expect(ids[0]).toMatch(/^gone_/);
    expect(JSON.stringify(votes)).not.toContain("undefined");
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 5, ratingCount: 1 });
  });

  it("a deletion that stopped half way ends with the same id", async () => {
    await completed("p1");
    await review("cust", "p1", 4);
    await review("trav", "p1", 5);
    await db().doc("rating_votes/trav_traveler_cust").update({ goneAs: "gone_first" });
    await db().doc("users/cust").delete();
    await deleteReviewData("cust");
    expect((await all("reviews")).map((r) => r.fromUid)).toEqual(["gone_first"]);
    expect((await all("rating_votes")).map((v) => v.id)).toEqual(["trav_traveler_gone_first"]);
  });

  it("removes or clears everything of Phase 8", async () => {
    await completed("o1");
    await review("cust", "o1", 2, at(1), "My words");
    await review("trav", "o1", 5);
    await completed("o2", "cust2");
    await review("cust2", "o2", 4);
    await review("trav", "o2", 4);
    await completed("o3");
    await review("cust", "o3", 1, at(2), "Waiting words");
    await registerDeviceHandler(call("cust", { installationId: PHONE, platform: "ios" }));
    await getInviteCodeHandler(call("cust"));
    await db().doc("referrals/cust").set({ inviterUid: "trav" });
    await db().doc("referrals/friend").set({ inviterUid: "cust" });
    await db().doc("trust_pairs/trav_cust").set({ travelerId: "trav", customerId: "cust" });
    await db().doc("trust_pairs/cust_x").set({ travelerId: "cust", customerId: "x" });
    await db().doc("alert_counts/cust").set({ day: "2027-01-10", places: [] });
    for (const name of ["safety_signals", "safety_counts"]) await db().doc(`${name}/cust`).set({ uid: "cust" });
    const running = await agreed(); // closing it adds entries during the deletion

    await deleteMyAccountHandler(call("cust"));

    expect(await status(running.id)).toBe("cancelled");
    expect(await inbox("cust")).toEqual([]);
    for (const col of ["safety_signals", "safety_counts", "push_devices", "invite_codes", "referrals", "trust_pairs", "alert_counts"]) {
      expect(await all(col), col).toEqual([]);
    }
    const reviews = await all("reviews");
    expect(reviews.map((r) => r.id).sort()).toEqual(["o1_customer", "o2_customer", "o2_traveler"]);
    const kept = reviews.find((r) => r.id === "o1_customer")!;
    expect(kept).toMatchObject({ text: null, scores: { overall: 2 }, fromSummary: { displayName: null, deleted: true } });
    expect(kept.fromUid).toMatch(/^gone_[0-9a-f]{24}$/);
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 3, ratingCount: 2 });
    expect(await get("traveler_stats/cust")).toBeUndefined();
    for (const col of ["reviews", "rating_votes", "notifications"]) {
      expect(JSON.stringify((await all(col)).filter((d) => d.fromUid === "cust" || d.toUid === "cust" || d.uid === "cust"))).toBe("[]");
    }
    // An admin can still hide the review of a deleted writer.
    await moderateReviewHandler(call("boss", { reviewId: "o1_customer", hide: true, reason: "offensive" }, { admin: true }));
    expect(await get("users/trav")).toMatchObject({ ratingAvg: 4, ratingCount: 1 });
  });
});
