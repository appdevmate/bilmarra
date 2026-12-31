/**
 * End-to-end test of Phase 9 through the real client SDK, the callables and
 * the triggers in the Functions emulator. The admin is made by the real
 * script (scripts/make_admin.mjs):
 * - a report of a person, seen on the dashboard, then a suspension: the
 *   trigger closes the trip and the request, the other person sees "closed",
 *   the profile is closed, the log has every step;
 * - a problem on hold is decided;
 * - a help request is answered and the answer can be read in the app;
 * - the test identity check gives Level 2;
 * - an admin claim opens nothing in the rules.
 */
import { execFileSync } from "node:child_process";
import { resolve } from "node:path";

import { deleteApp as deleteAdminApp, initializeApp as initAdmin, type App } from "firebase-admin/app";
import { getAuth as getAdminAuth } from "firebase-admin/auth";
import { GeoPoint, getFirestore as getAdminFirestore } from "firebase-admin/firestore";
import { getStorage as getAdminStorage } from "firebase-admin/storage";
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
import { connectAuthEmulator, getAuth, signInWithEmailAndPassword } from "firebase/auth";
import { collection, connectFirestoreEmulator, doc, getDoc, getDocs, getFirestore, limit, orderBy, query, type Firestore } from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, httpsCallable, type Functions } from "firebase/functions";
import { afterAll, beforeAll, describe, expect, it, vi } from "vitest";

import { reportId as reportKey } from "../../src/discovery";
import { DEFAULT_POLICY_VERSIONS, REGION } from "../../src/config";
import { realJpeg } from "../helpers/images";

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
type Doc = Record<string, unknown>;

async function signIn(name: string, email: string, password: string): Promise<Person> {
  const app = initializeApp({ projectId, apiKey: "demo-api-key" }, `e2e-adm-${name}`);
  const auth = getAuth(app);
  connectAuthEmulator(auth, `http://${host}:9099`, { disableWarnings: true });
  const { user } = await signInWithEmailAndPassword(auth, email, password);
  const db = getFirestore(app);
  connectFirestoreEmulator(db, host, 8080);
  const fn = getFunctions(app, REGION);
  connectFunctionsEmulator(fn, host, 5001);
  const p = { app, db, fn, uid: user.uid };
  people.push(p);
  return p;
}

async function person(name: string, n: number): Promise<Person> {
  const email = `e2e-adm-${name}-${stamp}@example.com`;
  await getAdminAuth(adminApp).createUser({ email, emailVerified: true, password: "Str0ng-pass!", phoneNumber: `+9743${n}${stamp}` });
  const p = await signIn(name, email, "Str0ng-pass!");
  await httpsCallable(p.fn, "createProfile")({
    displayName: `Adm ${name}`, city: "doha", preferredLanguage: "en", bio: null, ageConfirmed18: true,
    acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
  });
  return p;
}
const call = async <T = Doc>(p: Person, name: string, data: unknown): Promise<T> =>
  (await httpsCallable<unknown, T>(p.fn, name)(data)).data;
const seen = async (p: Person, path: string): Promise<Doc> => (await getDoc(doc(p.db, path))).data() ?? {};

async function agreedOrder(traveler: Person, customer: Person): Promise<{ tripId: string; id: string }> {
  const departure = Date.now() + 40 * 60_000;
  const { tripId } = await call<{ tripId: string }>(traveler, "publishTrip", {
    placeId: "e2e_adm_mall", category: "malls", departureAt: departure, expectedReturnAt: departure + 4 * HOUR,
    startAreaId: "doha", deliveryMethods: ["meetPublic"],
    capacity: { maxRequests: 2, smallItemsOnly: false, noFragile: false, maxWeightKg: null }, minServiceFeeQar: 10, notes: null,
  });
  const { requestId: id } = await call<{ requestId: string }>(customer, "createRequest", {
    tripId, itemName: "Coffee", description: null, quantity: 1, estimatedPriceQar: 40, maxBudgetQar: 50, suggestedFeeQar: 10,
    productUrl: null, brand: null, altAllowed: false, deliveryMethod: "meetPublic", instructions: null, allowedItemConfirmed: true,
  });
  const offerId = (await seen(traveler, `trip_requests/${id}`)).openOfferId;
  await call(traveler, "acceptOffer", { requestId: id, offerId, feeQar: 10 });
  return { tripId, id };
}

let boss: Person;
let traveler: Person;
let customer: Person;

beforeAll(async () => {
  adminApp = initAdmin({ projectId }, "e2e-admin-phase9");
  await getAdminFirestore(adminApp).doc("places/e2e_adm_mall").set({
    name: { ar: "مول", en: "Mall" }, category: "malls", areaId: "doha", areaName: { ar: "الدوحة", en: "Doha" }, point: new GeoPoint(25.3, 51.5),
  });
  const printed = execFileSync("node", [resolve(__dirname, "../../scripts/make_admin.mjs")], { encoding: "utf8" });
  const [, email, password] = /: (\S+) \/ (\S+)/.exec(printed)!;
  boss = await signIn("boss", email, password);
  traveler = await person("Traveler", 1);
  customer = await person("Customer", 2);
}, 60_000);

afterAll(async () => {
  // Other files count the places of the seed.
  await getAdminFirestore(adminApp).doc("places/e2e_adm_mall").delete();
  await Promise.all(people.map((p) => deleteApp(p.app)));
  await deleteAdminApp(adminApp);
});

describe("Phase 9 on all emulators", () => {
  it("make_admin refuses a project that is not demo-*", () => {
    expect(() =>
      execFileSync("node", [resolve(__dirname, "../../scripts/make_admin.mjs")], { env: { ...process.env, GCLOUD_PROJECT: "real-project" }, stdio: "pipe" }),
    ).toThrow(/Refusing/);
  });

  it("a problem is decided on the dashboard", async () => {
    const { id } = await agreedOrder(traveler, customer);
    await call(traveler, "advanceOrder", { orderId: id, fromStatus: "traveler_accepted", toStatus: "item_purchased" });
    const files = getAdminStorage(adminApp).bucket(`${projectId}.appspot.com`);
    await files.file(`chat_photos/${id}/p1.jpg`).save(await realJpeg(), { contentType: "image/jpeg" });
    await getAdminFirestore(adminApp).doc(`conversations/${id}/messages/p1`).set({
      senderId: customer.uid, kind: "photo", text: null, photoPath: `chat_photos/${id}/p1.jpg`, createdAt: new Date(), seq: 99,
    });
    await call(customer, "openDispute", { orderId: id, fromStatus: "item_purchased", reason: "wrong_item", note: "It is tea" });
    const list = await call<{ rows: Doc[] }>(boss, "adminList", { kind: "problems", status: "open" });
    const problem = list.rows.find((r) => r.orderId === id)!;
    expect(await call(boss, "adminGet", { kind: "problem", id: problem.id })).toMatchObject({ customerSide: { note: "It is tea" } });
    const copy = files.file(`evidence/disputes/${problem.id as string}/p1.jpg`);
    await vi.waitFor(async () => expect((await copy.exists())[0]).toBe(true), { timeout: 15_000, interval: 500 });
    await call(boss, "resolveDispute", { orderId: id, disputeId: problem.id, result: "completed", note: "Both agree now" });
    expect(await seen(customer, `orders/${id}`)).toMatchObject({ status: "completed" });
  });

  it("a chat photo is copied when the chat is reported", async () => {
    const { id } = await agreedOrder(traveler, customer);
    const admin = getAdminStorage(adminApp).bucket(`${projectId}.appspot.com`);
    await admin.file(`chat_photos/${id}/p1.jpg`).save(await realJpeg(), { contentType: "image/jpeg" });
    await getAdminFirestore(adminApp).doc(`conversations/${id}/messages/p1`).set({
      senderId: customer.uid, kind: "photo", text: null, photoPath: `chat_photos/${id}/p1.jpg`, createdAt: new Date(), seq: 99,
    });
    await call(traveler, "reportContent", { targetType: "conversation", targetId: id, reason: "offensive", note: null });
    const copy = admin.file(`evidence/reports/${reportKey(traveler.uid, "conversation", id)}/p1.jpg`);
    await vi.waitFor(async () => expect((await copy.exists())[0]).toBe(true), { timeout: 15_000, interval: 500 });
  });

  it("a help request is answered in the app", async () => {
    const { supportId } = await call<{ supportId: string }>(customer, "createSupportRequest", { topic: "other", text: "How do I change my city?" });
    await call(boss, "answerSupport", { supportId, text: "Open Profile, then Edit." });
    const messages = await getDocs(query(collection(customer.db, `support_requests/${supportId}/messages`), orderBy("createdAt"), limit(50)));
    expect(messages.docs.map((m) => m.get("byRole") as string)).toEqual(["person", "admin"]);
    await expect(getDoc(doc(traveler.db, `support_requests/${supportId}`))).rejects.toMatchObject({ code: "permission-denied" });
    await expect(getDoc(doc(boss.db, `support_requests/${supportId}`))).rejects.toMatchObject({ code: "permission-denied" });
  });

  it("the test identity check gives Level 2", async () => {
    await call(customer, "requestIdentityCheck", {});
    expect(await seen(customer, `traveler_verifications/${customer.uid}`)).toMatchObject({ status: "pending" });
    await call(boss, "decideIdentityCheck", { uid: customer.uid, decision: "approve" });
    expect(await seen(customer, `users/${customer.uid}`)).toMatchObject({ verificationLevel: 2 });
  });

  it("a report, then a suspension: the triggers close the trip and the order", async () => {
    const { tripId, id } = await agreedOrder(traveler, customer);
    await call(customer, "reportContent", { targetType: "user", targetId: traveler.uid, reason: "scam", note: null });
    const reportId = reportKey(customer.uid, "user", traveler.uid);
    expect(await call(boss, "adminGet", { kind: "report", id: reportId })).toMatchObject({ reported: { uid: traveler.uid, suspended: false } });
    await call(boss, "setSuspension", { uid: traveler.uid, suspended: true, reason: "scam", note: "Reported" });
    await call(boss, "decideReport", { reportId, decision: "resolved", note: "Suspended" });
    await vi.waitFor(
      async () => {
        expect(await seen(customer, `trip_requests/${id}`)).toMatchObject({ status: "cancelled", closeReason: "closed" });
        expect(await call(boss, "adminGet", { kind: "trip", id: tripId })).toMatchObject({ status: "cancelled" });
        expect(await call(boss, "adminGet", { kind: "user", id: traveler.uid })).toMatchObject({ suspended: true, cleanupDone: true });
      },
      { timeout: 15_000, interval: 500 },
    );
    await expect(getDoc(doc(customer.db, `users/${traveler.uid}`))).rejects.toMatchObject({ code: "permission-denied" });
    expect(await seen(traveler, `user_private/${traveler.uid}`)).toMatchObject({ suspension: { reason: "scam" } });
    await expect(call(customer, "adminList", { kind: "users" })).rejects.toMatchObject({ code: "functions/permission-denied" });
    const log = await call<{ rows: Doc[] }>(boss, "adminList", { kind: "log", userId: traveler.uid });
    expect(log.rows.map((r) => r.action)).toEqual(expect.arrayContaining(["view_report", "suspend", "decide_report"]));
  });
});
