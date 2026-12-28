/**
 * End-to-end test of Phase 7 orders through the real client SDK and the
 * callables running in the Functions emulator:
 * - agreed fee to delivered with the 6-digit code, then "I got it";
 * - Phase 8: both people review the completed order, the averages change and
 *   the list entries arrive; the app cannot write a review;
 * - Phase 8: the triggers write the (test) pushes and send trip alerts;
 * - the code cannot be used: a wrong try is counted, "I got it" still works;
 * - a problem puts the order on hold and is taken back;
 * - a cancelled order gives its place on the trip back;
 * - the app cannot write an order or read its secret; a stranger sees nothing.
 *
 * Run: npm run test:e2e   (builds, then starts all emulators)
 */
import { randomUUID } from "node:crypto";

import { deleteApp as deleteAdminApp, initializeApp as initAdmin, type App } from "firebase-admin/app";
import { getAuth as getAdminAuth } from "firebase-admin/auth";
import { GeoPoint, getFirestore as getAdminFirestore } from "firebase-admin/firestore";
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
import { connectAuthEmulator, getAuth, signInWithEmailAndPassword } from "firebase/auth";
import {
  collection,
  connectFirestoreEmulator,
  doc,
  getDoc,
  getDocs,
  getFirestore,
  limit,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  type DocumentData,
  type Firestore,
} from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, httpsCallable, type Functions } from "firebase/functions";
import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { DEFAULT_POLICY_VERSIONS, REGION } from "../../src/config";
import { runOrderLifecycle } from "../../src/orders";

const host = "127.0.0.1";
const projectId = "demo-bilmarra";
const HOUR = 3600_000;
const stamp = String(Date.now()).slice(-6);

interface Person {
  app: FirebaseApp;
  db: Firestore;
  fn: Functions;
  uid: string;
}

let adminApp: App;
const people: Person[] = [];

async function person(name: string, n: number, preferredLanguage = "en"): Promise<Person> {
  const email = `e2e-ord-${name}-${stamp}@example.com`;
  const user = await getAdminAuth(adminApp).createUser({
    email,
    password: "Str0ng-pass!",
    phoneNumber: `+9745${n}${stamp}`,
  });
  const app = initializeApp({ projectId, apiKey: "demo-api-key" }, `e2e-ord-${name}`);
  const auth = getAuth(app);
  connectAuthEmulator(auth, `http://${host}:9099`, { disableWarnings: true });
  await signInWithEmailAndPassword(auth, email, "Str0ng-pass!");
  const db = getFirestore(app);
  connectFirestoreEmulator(db, host, 8080);
  const fn = getFunctions(app, REGION);
  connectFunctionsEmulator(fn, host, 5001);
  await httpsCallable(fn, "createProfile")({
    displayName: `E2E ${name}`,
    city: "doha",
    preferredLanguage,
    bio: null,
    ageConfirmed18: true,
    acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
  });
  const p = { app, db, fn, uid: user.uid };
  people.push(p);
  return p;
}

const call = async <T>(p: Person, name: string, data: unknown): Promise<T> =>
  (await httpsCallable<unknown, T>(p.fn, name)(data)).data;

async function publish(p: Person, maxRequests: number): Promise<string> {
  const departure = Date.now() + 2 * HOUR;
  const { tripId } = await call<{ tripId: string }>(p, "publishTrip", {
    placeId: "e2e_ord_mall",
    category: "malls",
    departureAt: departure,
    expectedReturnAt: departure + 4 * HOUR,
    startAreaId: "doha",
    deliveryMethods: ["meetPublic"],
    capacity: { maxRequests, smallItemsOnly: false, noFragile: false, maxWeightKg: null },
    minServiceFeeQar: 10,
    notes: null,
  });
  return tripId;
}

function requestInput(tripId: string): Record<string, unknown> {
  return {
    tripId,
    itemName: "Starbucks coffee",
    description: null,
    quantity: 2,
    estimatedPriceQar: 40,
    maxBudgetQar: 50,
    suggestedFeeQar: 10,
    productUrl: null,
    brand: null,
    altAllowed: false,
    deliveryMethod: "meetPublic",
    instructions: null,
    allowedItemConfirmed: true,
  };
}

let traveler: Person;
let customer: Person;
let other: Person;
let tripId: string;

beforeAll(async () => {
  process.env.FIRESTORE_EMULATOR_HOST ??= `${host}:8080`;
  process.env.FIREBASE_AUTH_EMULATOR_HOST ??= `${host}:9099`;
  adminApp = initAdmin({ projectId }, "e2e-ord-admin");
  await getAdminFirestore(adminApp).doc("places/e2e_ord_mall").set({
    name: { ar: "مول", en: "Order Mall" },
    category: "malls",
    areaId: "doha",
    areaName: { ar: "الدوحة", en: "Doha" },
    point: new GeoPoint(25.3, 51.5),
    isSample: true,
  });
  traveler = await person("traveler", 1, "ar");
  customer = await person("customer", 2);
  other = await person("other", 3);
});

afterAll(async () => {
  const admin = getAdminFirestore(adminApp);
  await admin.doc("places/e2e_ord_mall").delete();
  for (const p of people) {
    for (const field of ["customerId", "travelerId"]) {
      const left = await admin.collection("trip_requests").where(field, "==", p.uid).get();
      for (const d of left.docs) {
        await admin.recursiveDelete(admin.doc(`orders/${d.id}`));
        await admin.doc(`order_secrets/${d.id}`).delete();
        await admin.recursiveDelete(d.ref);
      }
      const problems = await admin.collection("disputes").where(field, "==", p.uid).get();
      for (const d of problems.docs) await admin.recursiveDelete(d.ref);
    }
    for (const [name, field] of [["notifications", "uid"], ["push_log", "uid"], ["favorites", "uid"], ["reviews", "toUid"], ["rating_votes", "toUid"]] as const) {
      const left = await admin.collection(name).where(field, "==", p.uid).get();
      for (const d of left.docs) await d.ref.delete();
    }
    const trips = await admin.collection("trips").where("travelerId", "==", p.uid).get();
    for (const d of trips.docs) {
      await d.ref.delete();
      await admin.doc(`trips_public/${d.id}`).delete();
    }
    await deleteApp(p.app);
  }
  await deleteAdminApp(adminApp);
});

/** The customer asks and the traveler agrees: the order starts. */
async function agreed(): Promise<string> {
  const { requestId } = await call<{ requestId: string }>(customer, "createRequest", requestInput(tripId));
  const snap = await getDoc(doc(customer.db, "trip_requests", requestId));
  await call(traveler, "acceptOffer", { requestId, offerId: snap.get("openOfferId") as string, feeQar: 10 });
  return requestId;
}

const order = async (id: string): Promise<DocumentData | undefined> => (await getDoc(doc(customer.db, "orders", id))).data();
const advance = (orderId: string, fromStatus: string, toStatus: string): Promise<{ status: string }> =>
  call<{ status: string }>(traveler, "advanceOrder", { orderId, fromStatus, toStatus });
const accepted = async (): Promise<number> =>
  Number((await getAdminFirestore(adminApp).doc(`trips/${tripId}`).get()).get("acceptedRequests"));

describe("orders end to end", () => {
  beforeAll(async () => {
    tripId = await publish(traveler, 5);
    // The item can be bought from 1 hour before departure: the trip has
    // started by the time these tests run.
    await getAdminFirestore(adminApp)
      .doc(`trips/${tripId}`)
      .update({ departureAt: new Date(Date.now() + 30 * 60_000) });
  });

  it("agreed, bought, met, code typed, received, completed", async () => {
    const id = await agreed();
    expect(await order(id)).toMatchObject({ status: "traveler_accepted", agreedFeeQar: 10 });
    await advance(id, "traveler_accepted", "shopping");
    await advance(id, "shopping", "item_purchased");
    const { version } = await call<{ version: number }>(customer, "setMeetingPoint", {
      orderId: id,
      type: "place",
      placeId: "e2e_ord_mall",
      note: "Main gate",
    });
    await call(traveler, "agreeMeetingPoint", { orderId: id, version });
    expect((await order(id))?.meetingPoint).toMatchObject({ agreed: true, byRole: "customer" });
    await advance(id, "item_purchased", "ready_for_handover");

    const { code } = await call<{ code: string }>(customer, "createDeliveryCode", { orderId: id });
    expect(code).toMatch(/^[0-9]{6}$/);
    await expect(call(traveler, "createDeliveryCode", { orderId: id })).rejects.toMatchObject({
      code: "functions/permission-denied",
    });
    // The customer cannot send the live code in the chat.
    await expect(
      call(customer, "sendMessage", {
        requestId: id,
        clientMessageId: "7b1f2a34-0c1d-4e5f-8a9b-0c1d2e3f4a5b",
        kind: "text",
        text: `My code is ${code}`,
      }),
    ).rejects.toMatchObject({
      message: expect.stringContaining("code-in-text") as string,
    });

    const wrong = code === "111111" ? "222222" : "111111";
    expect(await call(traveler, "submitDeliveryCode", { orderId: id, code: wrong })).toEqual({
      result: "wrong",
      triesLeft: 4,
    });
    expect(await call(traveler, "submitDeliveryCode", { orderId: id, code })).toMatchObject({ result: "delivered" });
    expect((await order(id))?.meetingPoint).toBeNull();
    await call(customer, "confirmReceipt", { orderId: id, fromStatus: "delivered" });
    expect(await order(id)).toMatchObject({ status: "customer_confirmed" });

    const events = await getDocs(query(collection(customer.db, "orders", id, "events"), orderBy("version"), limit(50)));
    expect(events.docs.map((e) => e.get("to") as string)).toEqual([
      "traveler_accepted",
      "shopping",
      "item_purchased",
      "ready_for_handover",
      "delivered",
      "customer_confirmed",
    ]);
    const request = await getDoc(doc(traveler.db, "trip_requests", id));
    expect(request.get("orderStatus")).toBe("customer_confirmed");

    // 24 hours later the job completes it (the clock is moved here).
    const counts = async (): Promise<number[]> =>
      Promise.all(
        [customer, traveler].map(async (p) =>
          Number((await getAdminFirestore(adminApp).doc(`users/${p.uid}`).get()).get("completedOrders")),
        ),
      );
    const before = await counts();
    await getAdminFirestore(adminApp).doc(`orders/${id}`).update({ deadlineAt: new Date(Date.now() - 1000) });
    await runOrderLifecycle();
    expect(await order(id)).toMatchObject({ status: "completed" });
    expect(await counts()).toEqual(before.map((n) => n + 1));
    expect((await getDoc(doc(customer.db, "conversations", id))).get("state")).toBe("read_only");

    // Phase 8: reviews. The first one stays hidden until the second is in.
    const scores = { communication: 5, reliability: 5, timeliness: 4, overall: 5 };
    const mine = doc(customer.db, "reviews", `${id}_customer`);
    await expect(setDoc(mine, { scores })).rejects.toMatchObject({ code: "permission-denied" });
    expect(await call(customer, "submitReview", { orderId: id, scores, text: "Fast and kind" })).toEqual({ state: "waiting" });
    expect((await getDoc(mine)).get("state")).toBe("waiting");
    await expect(getDoc(doc(traveler.db, "reviews", `${id}_customer`))).rejects.toMatchObject({ code: "permission-denied" });
    expect(
      await call(traveler, "submitReview", { orderId: id, scores: { ...scores, overall: 4 }, text: null }),
    ).toEqual({ state: "published" });
    expect((await getDoc(doc(traveler.db, "reviews", `${id}_customer`))).data()).toMatchObject({
      state: "published",
      text: "Fast and kind",
    });
    expect((await getDoc(doc(customer.db, "users", traveler.uid))).data()).toMatchObject({ ratingAvg: 5, ratingCount: 1 });
    expect((await getDoc(doc(traveler.db, "users", customer.uid))).data()).toMatchObject({
      customerRatingAvg: 4,
      customerRatingCount: 1,
    });

    // The list of the traveler; only "read" can be written, only by the owner.
    const inbox = await getDocs(
      query(collection(traveler.db, "notifications"), where("uid", "==", traveler.uid), orderBy("createdAt", "desc"), limit(30)),
    );
    const types = inbox.docs.map((d) => d.get("type") as string);
    for (const type of ["new_request", "new_review", "leave_review", "customer_confirmed"]) expect(types).toContain(type);
    expect(JSON.stringify(inbox.docs.map((d) => d.data()))).not.toContain("Starbucks");
    const first = inbox.docs[0];
    await updateDoc(first.ref, { readAt: serverTimestamp() });
    await expect(updateDoc(first.ref, { type: "new_offer" })).rejects.toMatchObject({ code: "permission-denied" });
    await expect(getDoc(doc(customer.db, "notifications", first.id))).rejects.toMatchObject({ code: "permission-denied" });
  });

  it("without the code: the customer says \"I got it\"", async () => {
    const id = await agreed();
    await advance(id, "traveler_accepted", "item_purchased");
    await expect(
      call(customer, "cancelOrder", { orderId: id, fromStatus: "item_purchased", reason: "other" }),
    ).rejects.toMatchObject({
      message: expect.stringContaining("move-not-allowed") as string,
    });
    await call(customer, "confirmReceipt", { orderId: id, fromStatus: "item_purchased" });
    expect(await order(id)).toMatchObject({ status: "customer_confirmed" });
  });

  it("a problem holds the order until it is taken back", async () => {
    const id = await agreed();
    await advance(id, "traveler_accepted", "item_purchased");
    await call(customer, "openDispute", {
      orderId: id,
      fromStatus: "item_purchased",
      reason: "wrong_item",
      note: "Tea, not coffee",
    });
    const held = await order(id);
    expect(held).toMatchObject({ status: "disputed", dispute: { byRole: "customer", reason: "wrong_item" } });
    expect(JSON.stringify(held)).not.toContain("Tea");
    await expect(getDoc(doc(traveler.db, "disputes", String((held?.dispute as DocumentData).id)))).rejects.toMatchObject({
      code: "permission-denied",
    });
    await expect(advance(id, "item_purchased", "ready_for_handover")).rejects.toMatchObject({
      message: expect.stringContaining("order-changed") as string,
    });
    await call(customer, "withdrawDispute", { orderId: id, disputeId: String((held?.dispute as DocumentData).id) });
    expect(await order(id)).toMatchObject({ status: "item_purchased", dispute: null });
  });

  it("cancel gives the place back and closes the chat", async () => {
    const id = await agreed();
    const before = await accepted();
    await call(customer, "cancelOrder", { orderId: id, fromStatus: "traveler_accepted", reason: "changed_plans" });
    expect(await accepted()).toBe(before - 1);
    expect(await order(id)).toMatchObject({ status: "cancelled", closeReason: "by_customer" });
    const chat = await getDoc(doc(customer.db, "conversations", id));
    expect(chat.get("state")).toBe("read_only");
  });

  it("Phase 8 triggers: pushes in each language, chat pushes and trip alerts", async () => {
    const admin = getAdminFirestore(adminApp);
    /** Waits for a trigger: asks again until [found] or 15 seconds passed. */
    const until = async (what: string, found: () => Promise<boolean>): Promise<void> => {
      const end = Date.now() + 15_000;
      while (!(await found())) {
        if (Date.now() > end) throw new Error(`no trigger result: ${what}`);
        await new Promise((r) => setTimeout(r, 200));
      }
    };
    const pushes = async (p: Person, type: string): Promise<DocumentData[]> =>
      (await admin.collection("push_log").where("uid", "==", p.uid).get()).docs.map((d) => d.data()).filter((d) => d.type === type);

    const id = await agreed();
    await until("accept push", async () => (await pushes(customer, "offer_accepted")).some((m) => m.route === `/orders/requests/${id}`));
    await until("request push", async () => (await pushes(traveler, "new_request")).some((m) => m.route === `/orders/requests/${id}`));
    const [en] = await pushes(customer, "offer_accepted");
    expect(en).toMatchObject({ language: "en", title: "Request accepted" });
    expect((await pushes(traveler, "new_request"))[0]).toMatchObject({ language: "ar", title: "طلب جديد" });

    await call(customer, "sendMessage", { requestId: id, clientMessageId: randomUUID(), kind: "text", text: "Two sugars please" });
    await until("chat push", async () => (await pushes(traveler, "new_message")).length > 0);
    expect(JSON.stringify(await pushes(traveler, "new_message"))).not.toContain("sugars");

    // The switch reaches the saved place, then a new trip there tells them.
    await call(other, "setFavorite", { type: "destination", targetId: "e2e_ord_mall", saved: true });
    await updateDoc(doc(other.db, "user_private", other.uid), {
      notificationPrefs: { orders: true, messages: true, reviews: true, tripAlerts: true },
      updatedAt: serverTimestamp(),
    });
    await until("alert switch", async () =>
      (await admin.doc(`favorites/${other.uid}_destination_e2e_ord_mall`).get()).get("alerts") === true);
    const alertTrip = await publish(traveler, 1);
    await until("trip alert", async () => (await admin.doc(`notifications/alert_${alertTrip}_${other.uid}`).get()).exists);
  });

  it("the app cannot write orders or read secrets; strangers see nothing", async () => {
    const id = await agreed();
    const denied = { code: "permission-denied" };
    await expect(updateDoc(doc(traveler.db, "orders", id), { status: "completed" })).rejects.toMatchObject(denied);
    await expect(getDoc(doc(customer.db, "order_secrets", id))).rejects.toMatchObject(denied);
    await expect(getDoc(doc(other.db, "orders", id))).rejects.toMatchObject(denied);
    await expect(call(other, "confirmReceipt", { orderId: id, fromStatus: "traveler_accepted" })).rejects.toMatchObject({
      code: "functions/not-found",
    });
  });
});
