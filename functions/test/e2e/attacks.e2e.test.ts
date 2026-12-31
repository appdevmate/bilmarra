/**
 * Attack test (Phase 10, plan section 4): real signed-in people with the real
 * client SDK try known attacks on the running rules and functions. Every
 * attack must be refused, and at the end the data of the two victims must be
 * the same as before.
 *
 * Run: npm run test:e2e
 */
import { deleteApp as deleteAdminApp, initializeApp as initAdmin, type App } from "firebase-admin/app";
import { getAuth as getAdminAuth } from "firebase-admin/auth";
import { GeoPoint, getFirestore as getAdminFirestore } from "firebase-admin/firestore";
import { getStorage as getAdminStorage } from "firebase-admin/storage";
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
import { connectAuthEmulator, getAuth, signInWithEmailAndPassword } from "firebase/auth";
import {
  collection,
  collectionGroup,
  connectFirestoreEmulator,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  getFirestore,
  limit,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  type Firestore,
} from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, httpsCallable, type Functions } from "firebase/functions";
import { connectStorageEmulator, getBytes, getStorage, listAll, ref, uploadBytes, type FirebaseStorage } from "firebase/storage";
import { afterAll, beforeAll, describe, expect, it, vi } from "vitest";

import { DEFAULT_POLICY_VERSIONS, REGION } from "../../src/config";

const host = "127.0.0.1";
const projectId = "demo-bilmarra";
const bucket = `${projectId}.appspot.com`;
const HOUR = 3600_000;
const stamp = String(Date.now()).slice(-6);
const PASSWORD = "Str0ng-pass!";

interface Person {
  app: FirebaseApp;
  db: Firestore;
  fn: Functions;
  files: FirebaseStorage;
  uid: string;
  phone: string;
}
let adminApp: App;
const people: Person[] = [];
const admin = (): ReturnType<typeof getAdminFirestore> => getAdminFirestore(adminApp);

async function person(name: string, n: number, withPhone = true): Promise<Person> {
  const email = `e2e-att-${name}-${stamp}@example.com`;
  const phone = `+9746${n}${stamp}`;
  const { uid } = await getAdminAuth(adminApp).createUser({ email, password: PASSWORD, ...(withPhone ? { phoneNumber: phone } : {}) });
  const app = initializeApp({ projectId, apiKey: "demo-api-key", storageBucket: bucket }, `e2e-att-${name}`);
  const auth = getAuth(app);
  connectAuthEmulator(auth, `http://${host}:9099`, { disableWarnings: true });
  await signInWithEmailAndPassword(auth, email, PASSWORD);
  const db = getFirestore(app);
  connectFirestoreEmulator(db, host, 8080);
  const fn = getFunctions(app, REGION);
  connectFunctionsEmulator(fn, host, 5001);
  const files = getStorage(app);
  connectStorageEmulator(files, host, 9199);
  const p = { app, db, fn, files, uid, phone };
  people.push(p);
  await call(p, "createProfile", {
    displayName: `Attack ${name}`,
    city: "doha",
    preferredLanguage: "en",
    bio: null,
    ageConfirmed18: true,
    acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
  });
  return p;
}
const call = async <T>(p: Person, name: string, data: unknown): Promise<T> => (await httpsCallable<unknown, T>(p.fn, name)(data)).data;

let traveler: Person;
let customer: Person;
let thief: Person;
let noPhone: Person;
let tripId: string;
let id: string;
let before = "";

/** Everything of the two victims, as text. */
async function victims(): Promise<string> {
  const docs = [
    ...[traveler, customer].flatMap((p) => [`users/${p.uid}`, `user_private/${p.uid}`, `account_status/${p.uid}`]),
    `trips/${tripId}`, `trips_public/${tripId}`, `trip_requests/${id}`, `orders/${id}`, `order_secrets/${id}`, `conversations/${id}`,
  ];
  const all = await Promise.all(docs.map((d) => admin().doc(d).get()));
  const inside = await Promise.all(
    [`conversations/${id}/messages`, `orders/${id}/events`, `trip_requests/${id}/offers`].map((c) => admin().collection(c).get()),
  );
  return JSON.stringify([...all, ...inside.flatMap((s) => s.docs)].map((d) => [d.ref.path, d.data() ?? null]));
}

beforeAll(async () => {
  process.env.FIRESTORE_EMULATOR_HOST ??= `${host}:8080`;
  process.env.FIREBASE_AUTH_EMULATOR_HOST ??= `${host}:9099`;
  process.env.FIREBASE_STORAGE_EMULATOR_HOST ??= `${host}:9199`;
  adminApp = initAdmin({ projectId, storageBucket: bucket }, "e2e-att-admin");
  await admin().doc("places/e2e_att_mall").set({
    name: { ar: "مول", en: "Attack Mall" },
    category: "malls",
    areaId: "doha",
    areaName: { ar: "الدوحة", en: "Doha" },
    point: new GeoPoint(25.3, 51.5),
    isSample: true,
  });
  [traveler, customer, thief, noPhone] = await Promise.all([
    person("traveler", 1), person("customer", 2), person("thief", 3), person("nophone", 4, false),
  ]);
  const departure = Date.now() + 30 * 60_000;
  ({ tripId } = await call<{ tripId: string }>(traveler, "publishTrip", {
    placeId: "e2e_att_mall",
    category: "malls",
    departureAt: departure,
    expectedReturnAt: departure + 4 * HOUR,
    startAreaId: "doha",
    deliveryMethods: ["meetPublic"],
    capacity: { maxRequests: 5, smallItemsOnly: false, noFragile: false, maxWeightKg: null },
    minServiceFeeQar: 10,
    notes: null,
  }));
  ({ requestId: id } = await call<{ requestId: string }>(customer, "createRequest", requestInput()));
  const offerId = (await admin().doc(`trip_requests/${id}`).get()).get("openOfferId") as string;
  await call(traveler, "acceptOffer", { requestId: id, offerId, feeQar: 10 });
  await call(customer, "sendMessage", { requestId: id, clientMessageId: "11111111-1111-4111-8111-111111111111", kind: "text", text: "Hi" });
  await call(customer, "sharePhone", { requestId: id });
  await call(traveler, "advanceOrder", { orderId: id, fromStatus: "traveler_accepted", toStatus: "item_purchased" });
  await call(traveler, "advanceOrder", { orderId: id, fromStatus: "item_purchased", toStatus: "ready_for_handover" });
  await call(customer, "createDeliveryCode", { orderId: id });
  await getAdminStorage(adminApp).bucket().file(`chat_uploads/${customer.uid}/pending.jpg`).save(Buffer.from("x"), { contentType: "image/jpeg" });
  // The triggers (counters, copies) finish first: two same looks in a row.
  await vi.waitFor(
    async () => {
      const now = await victims();
      const same = now === before;
      before = now;
      expect(same && (await admin().doc(`trips_public/${tripId}`).get()).exists).toBe(true);
    },
    { timeout: 30_000, interval: 1500 },
  );
}, 60_000);

function requestInput(): Record<string, unknown> {
  return {
    tripId, itemName: "Coffee", description: null, quantity: 1, estimatedPriceQar: 40, maxBudgetQar: 50, suggestedFeeQar: 10,
    productUrl: null, brand: null, altAllowed: false, deliveryMethod: "meetPublic", instructions: null, allowedItemConfirmed: true,
  };
}

afterAll(async () => {
  const db = admin();
  await db.recursiveDelete(db.doc(`orders/${id}`));
  await db.doc(`order_secrets/${id}`).delete();
  await db.recursiveDelete(db.doc(`conversations/${id}`));
  await db.recursiveDelete(db.doc(`trip_requests/${id}`));
  await db.doc(`trips/${tripId}`).delete();
  await db.doc(`trips_public/${tripId}`).delete();
  await db.doc("places/e2e_att_mall").delete();
  await Promise.all(people.map((p) => deleteApp(p.app)));
  await deleteAdminApp(adminApp);
});

/** The rules: one answer. "ok" or a crash is a failed test. */
const RULES = { "permission-denied": true, "storage/unauthorized": true } as Record<string, boolean>;
type Attack = [name: string, run: () => Promise<unknown>];
const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xd9]);
const image = { contentType: "image/jpeg" };

/** Changes sent straight to the database. */
const writes: Attack[] = [
  ["give myself a 5-star rating", () => updateDoc(doc(thief.db, "users", thief.uid), { ratingAvg: 5, ratingCount: 100 })],
  ["give myself the trusted badge", () => updateDoc(doc(thief.db, "users", thief.uid), { trustedTraveler: true })],
  ["give myself a verified identity", () => updateDoc(doc(thief.db, "users", thief.uid), { verificationLevel: 2 })],
  ["make myself admin in my profile", () => updateDoc(doc(thief.db, "user_private", thief.uid), { role: "admin", updatedAt: serverTimestamp() })],
  ["say my phone is confirmed", () => updateDoc(doc(thief.db, "user_private", thief.uid), { phone: customer.phone, updatedAt: serverTimestamp() })],
  ["end my own suspension", () => setDoc(doc(thief.db, "account_status", thief.uid), { suspended: false })],
  ["change the name of another person", () => updateDoc(doc(thief.db, "users", customer.uid), { displayName: "Hacked" })],
  ["skip the order to completed", () => updateDoc(doc(traveler.db, "orders", id), { status: "completed" })],
  ["change the agreed fee", () => updateDoc(doc(traveler.db, "orders", id), { agreedFeeQar: 1000 })],
  ["write an order step by hand", () => setDoc(doc(traveler.db, "orders", id, "events", "99"), { to: "delivered" })],
  ["write a message as the other person", () =>
    setDoc(doc(traveler.db, "conversations", id, "messages", `${customer.uid}_x`), { senderId: customer.uid, text: "I got it" })],
  ["add myself to a chat", () => updateDoc(doc(thief.db, "conversations", id), { participantIds: [thief.uid, customer.uid] })],
  ["write a review by hand", () => setDoc(doc(customer.db, "reviews", `${id}_x`), { toUid: traveler.uid, scores: { overall: 1 } })],
  ["remove a block that is not mine", () => deleteDoc(doc(thief.db, "blocks", `${customer.uid}_${thief.uid}`))],
  ["fill the saved places of another person", () => setDoc(doc(thief.db, "saved_locations", `${customer.uid}_0`), { uid: thief.uid, label: "x", areaId: "doha", createdAt: serverTimestamp(), updatedAt: serverTimestamp() })],
  ["save an 11th place", () => setDoc(doc(thief.db, "saved_locations", `${thief.uid}_10`), { uid: thief.uid, label: "x", areaId: "doha", createdAt: serverTimestamp(), updatedAt: serverTimestamp() })],
  ["change the settings of the app", () => setDoc(doc(thief.db, "app_settings", "public"), { internationalEnabled: true })],
  ["make a new collection", () => setDoc(doc(thief.db, "my_stuff", "x"), { a: 1 })],
];

/** Things only other people may see. */
const reads: Attack[] = [
  ["the private profile of another person", () => getDoc(doc(thief.db, "user_private", customer.uid))],
  ["the list of all people", () => getDocs(query(collection(thief.db, "users"), limit(5)))],
  ["a chat of other people", () => getDoc(doc(thief.db, "conversations", id))],
  ["the messages of other people", () => getDocs(query(collection(thief.db, "conversations", id, "messages"), limit(5)))],
  ["every message in the app", () => getDocs(query(collectionGroup(thief.db, "messages"), limit(5)))],
  ["a shared phone number", () => getDoc(doc(thief.db, "conversations", id, "shared_phones", customer.uid))],
  ["every shared phone number", () => getDocs(query(collectionGroup(thief.db, "shared_phones"), limit(5)))],
  ["an order of other people", () => getDoc(doc(thief.db, "orders", id))],
  ["a request of other people", () => getDoc(doc(thief.db, "trip_requests", id))],
  ["the requests of a customer", () => getDocs(query(collection(thief.db, "trip_requests"), where("customerId", "==", customer.uid), limit(5)))],
  ["the delivery code, as the traveler", () => getDoc(doc(traveler.db, "order_secrets", id))],
  ["the reports", () => getDocs(query(collection(thief.db, "reports"), limit(5)))],
  ["the admin log", () => getDocs(query(collection(thief.db, "admin_audit_logs"), limit(5)))],
  ["all trips at once", () => getDocs(query(collection(thief.db, "trips"), where("status", "in", ["published", "active"]), limit(21)))],
  ["exact times without a confirmed phone", () => getDoc(doc(noPhone.db, "trips", tripId))],
  ["the list of blocked phones", () => getDocs(query(collection(thief.db, "rejoin_blocks"), limit(5)))],
];

const files: Attack[] = [
  ["put a file in the upload slot of another person", () => uploadBytes(ref(thief.files, `chat_uploads/${customer.uid}/pending.jpg`), jpeg, image)],
  ["read the upload slot of another person", () => getBytes(ref(thief.files, `chat_uploads/${customer.uid}/pending.jpg`))],
  ["replace a profile photo without the check", () => uploadBytes(ref(thief.files, `users/${thief.uid}/avatar.jpg`), jpeg, image)],
  ["upload a web page as a photo", () => uploadBytes(ref(thief.files, `avatar_uploads/${thief.uid}/pending.jpg`), jpeg, { contentType: "text/html" })],
  ["list the chat photos", () => listAll(ref(thief.files, `chat_photos/${id}`))],
];

/** The server functions, with ids the thief should not know. All input is
 * right except for the attack itself, and the answer must be the exact one. */
const functions: [name: string, answer: string, run: () => Promise<unknown>][] = [
  ["move an order of other people", "not-found/order-not-found", () => call(thief, "advanceOrder", { orderId: id, fromStatus: "ready_for_handover", toStatus: "shopping" })],
  ["deliver without the code, as the traveler", "failed-precondition/move-not-allowed", () => call(traveler, "advanceOrder", { orderId: id, fromStatus: "ready_for_handover", toStatus: "delivered" })],
  ["go back a step", "failed-precondition/", () => call(traveler, "advanceOrder", { orderId: id, fromStatus: "ready_for_handover", toStatus: "shopping" })],
  ["cancel after the item was bought", "failed-precondition/", () => call(customer, "cancelOrder", { orderId: id, fromStatus: "ready_for_handover", reason: "changed_plans" })],
  ["get the delivery code as the traveler", "permission-denied/customer-only", () => call(traveler, "createDeliveryCode", { orderId: id })],
  ["confirm for the customer", "permission-denied/customer-only", () => call(traveler, "confirmReceipt", { orderId: id, fromStatus: "ready_for_handover" })],
  ["guess the code of other people", "not-found/order-not-found", () => call(thief, "submitDeliveryCode", { orderId: id, code: "123456" })],
  ["write in a chat of other people", "not-found/request-not-found", () => call(thief, "sendMessage", { requestId: id, clientMessageId: "22222222-2222-4222-8222-222222222222", kind: "text", text: "Hi" })],
  ["share a number in a chat of other people", "not-found/request-not-found", () => call(thief, "sharePhone", { requestId: id })],
  ["agree a fee twice", "failed-precondition/", () => call(customer, "acceptOffer", { requestId: id, offerId: "x", feeQar: 1 })],
  ["review before the order is completed", "failed-precondition/", () => call(customer, "submitReview", { orderId: id, scores: { communication: 1, reliability: 1, timeliness: 1, overall: 1 }, text: null })],
  ["change the trip of another person", "not-found/trip-not-found", () => call(thief, "cancelTrip", { tripId })],
  ["ask on my own trip", "failed-precondition/own-trip", () => call(traveler, "createRequest", requestInput())],
  ["send a role with my profile", "invalid-argument/invalid-role", () => call(thief, "updateProfile", { displayName: "Thief", city: "doha", bio: null, role: "admin" })],
  ["use the admin functions", "permission-denied/admin-only", () => call(thief, "adminList", { kind: "users" })],
  ["see a phone number as an admin", "permission-denied/admin-only", () => call(thief, "adminRevealContact", { uid: customer.uid })],
  ["suspend a person", "permission-denied/admin-only", () => call(thief, "setSuspension", { uid: customer.uid, suspended: true, reason: "scam", note: "Three reports" })],
  ["a path in an id", "invalid-argument/invalid-tripId", () => call(thief, "cancelTrip", { tripId: `../user_private/${customer.uid}` })],
];

describe("attacks with a normal sign-in are refused", () => {
  const codeOf = (run: () => Promise<unknown>): Promise<{ code: string; message: string }> =>
    run().then(
      () => ({ code: "ok", message: "" }),
      (e: { code?: string; message?: string }) => ({ code: String(e.code ?? "crash"), message: String(e.message) }),
    );
  for (const [title, list] of [["write", writes], ["read", reads], ["files", files]] as const) {
    describe(title, () => {
      it.each(list)("%s", async (_name, run) => {
        const { code } = await codeOf(run);
        expect(RULES, code).toHaveProperty([code]);
      });
    });
  }
  it.each(functions)("function: %s", async (_name, answer, run) => {
    const { code, message } = await codeOf(run);
    const [wanted, text] = answer.split("/");
    expect(`${code}: ${message}`).toContain(`functions/${wanted}: ${text}`);
  });

  it("nothing of the two victims changed", async () => {
    expect(await victims()).toBe(before);
  });

  it("the thief has no more rights than before", async () => {
    const me = (await admin().doc(`users/${thief.uid}`).get()).data() ?? {};
    expect(me.ratingCount ?? 0).toBe(0);
    expect(me.trustedTraveler ?? false).toBe(false);
    expect((await admin().doc(`user_private/${thief.uid}`).get()).get("phone")).toBe(thief.phone);
    expect((await getAdminAuth(adminApp).getUser(thief.uid)).customClaims ?? {}).toEqual({});
  });
});
