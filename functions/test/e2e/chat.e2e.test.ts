/**
 * End-to-end test of Phase 6 chat through the real client SDK and the
 * callables running in the Functions emulator (plan v2.1 section 7):
 * - two people chat live (listener), with unread counts and "Seen";
 * - a stranger cannot read the chat; nobody writes it from the app;
 * - Share my number after the fee is agreed, then Stop sharing;
 * - a block makes the chat read-only and closes the request.
 *
 * Run: npm run test:e2e   (builds, then starts all emulators)
 */
import { deleteApp as deleteAdminApp, initializeApp as initAdmin, type App } from "firebase-admin/app";
import { getAuth as getAdminAuth } from "firebase-admin/auth";
import { GeoPoint, getFirestore as getAdminFirestore } from "firebase-admin/firestore";
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
import { connectAuthEmulator, getAuth, signInWithEmailAndPassword } from "firebase/auth";
import { randomUUID } from "node:crypto";

import {
  collection,
  connectFirestoreEmulator,
  doc,
  getDoc,
  getDocs,
  getFirestore,
  limit,
  onSnapshot,
  orderBy,
  query,
  setDoc,
  updateDoc,
  type Firestore,
} from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, httpsCallable, type Functions } from "firebase/functions";
import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { DEFAULT_POLICY_VERSIONS, REGION } from "../../src/config";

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

async function person(name: string, n: number): Promise<Person> {
  const email = `e2e-chat-${name}-${stamp}@example.com`;
  const user = await getAdminAuth(adminApp).createUser({
    email,
    password: "Str0ng-pass!",
    phoneNumber: `+9747${n}${stamp}`,
  });
  const app = initializeApp({ projectId, apiKey: "demo-api-key" }, `e2e-chat-${name}`);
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
    preferredLanguage: "en",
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
    placeId: "e2e_chat_mall",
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

beforeAll(async () => {
  process.env.FIRESTORE_EMULATOR_HOST ??= `${host}:8080`;
  process.env.FIREBASE_AUTH_EMULATOR_HOST ??= `${host}:9099`;
  adminApp = initAdmin({ projectId }, "e2e-chat-admin");
  await getAdminFirestore(adminApp).doc("places/e2e_chat_mall").set({
    name: { ar: "مول", en: "Chat Mall" },
    category: "malls",
    areaId: "doha",
    areaName: { ar: "الدوحة", en: "Doha" },
    point: new GeoPoint(25.3, 51.5),
    isSample: true,
  });
  traveler = await person("traveler", 1);
  customer = await person("customer", 2);
  other = await person("other", 3);
});

afterAll(async () => {
  const admin = getAdminFirestore(adminApp);
  await admin.doc("places/e2e_chat_mall").delete();
  for (const p of people) {
    for (const field of ["customerId", "travelerId"]) {
      const left = await admin.collection("trip_requests").where(field, "==", p.uid).get();
      for (const d of left.docs) {
        await admin.recursiveDelete(d.ref);
        await admin.recursiveDelete(admin.doc(`conversations/${d.id}`));
      }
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


async function waitFor<T>(read: () => Promise<T>, ok: (v: T) => boolean): Promise<T> {
  for (let i = 0; i < 50; i++) {
    const v = await read();
    if (ok(v)) return v;
    await new Promise((r) => setTimeout(r, 200));
  }
  throw new Error("timed out");
}

const say = (p: Person, requestId: string, text: string): Promise<{ messageId: string }> =>
  call<{ messageId: string }>(p, "sendMessage", { requestId, clientMessageId: randomUUID(), kind: "text", text });

describe("chat (client SDK -> callables)", () => {
  it("two people chat live, with unread counts and read receipts; a stranger sees nothing", async () => {
    const tripId = await publish(traveler, 2);
    const { requestId } = await call<{ requestId: string }>(customer, "createRequest", requestInput(tripId));

    // The traveler listens to the newest 50 messages (the app's query).
    const seen: string[] = [];
    const stop = onSnapshot(
      query(collection(traveler.db, `conversations/${requestId}/messages`), orderBy("createdAt", "desc"), limit(50)),
      (snap) => {
        seen.splice(0, seen.length, ...snap.docs.map((d) => String(d.get("text"))));
      },
    );
    await say(customer, requestId, "Hi! Large size please");
    await say(traveler, requestId, "OK");
    await waitFor(() => Promise.resolve(seen.length), (n) => n === 2);
    stop();
    expect(seen).toEqual(["OK", "Hi! Large size please"]);

    const state = await getDoc(doc(traveler.db, `chat_state/${traveler.uid}`));
    expect(state.get("unreadTotal")).toBe(1);
    await call(traveler, "markConversationRead", { requestId });
    const conv = await getDoc(doc(customer.db, `conversations/${requestId}`));
    expect(conv.get(`unread.${traveler.uid}`)).toBe(0);
    expect(conv.get(`lastReadAt.${traveler.uid}`)).not.toBeNull();

    await expect(getDoc(doc(other.db, `conversations/${requestId}`))).rejects.toMatchObject({ code: "permission-denied" });
    await expect(
      getDocs(query(collection(other.db, `conversations/${requestId}/messages`), limit(50))),
    ).rejects.toMatchObject({ code: "permission-denied" });
    await expect(
      setDoc(doc(customer.db, `conversations/${requestId}/messages/${customer.uid}_x`), { senderId: customer.uid, text: "x" }),
    ).rejects.toMatchObject({ code: "permission-denied" });
    await expect(updateDoc(doc(customer.db, `conversations/${requestId}`), { state: "open" })).rejects.toMatchObject({
      code: "permission-denied",
    });
  });

  it("Share my number after agreement; the other person reads it; Stop sharing removes it", async () => {
    const tripId = await publish(traveler, 2);
    const { requestId } = await call<{ requestId: string }>(customer, "createRequest", requestInput(tripId));
    const refused = await call(customer, "sharePhone", { requestId }).catch((e: unknown) => e);
    expect(String((refused as Error).message)).toContain("not-agreed");
    const snap = await getDoc(doc(traveler.db, `trip_requests/${requestId}`));
    await call(traveler, "acceptOffer", { requestId, offerId: snap.get("openOfferId") as string, feeQar: 10 });
    await call(customer, "sharePhone", { requestId });
    const shared = await getDoc(doc(traveler.db, `conversations/${requestId}/shared_phones/${customer.uid}`));
    expect(String(shared.get("phone"))).toMatch(/^\+9747/);
    await expect(getDoc(doc(other.db, `conversations/${requestId}/shared_phones/${customer.uid}`))).rejects.toMatchObject({
      code: "permission-denied",
    });
    await call(customer, "stopSharingPhone", { requestId });
    const gone = await getDoc(doc(traveler.db, `conversations/${requestId}/shared_phones/${customer.uid}`));
    expect(gone.exists()).toBe(false);
  });

  it("block: the chat becomes read-only and the request closes with a neutral reason", async () => {
    const tripId = await publish(traveler, 2);
    const { requestId } = await call<{ requestId: string }>(other, "createRequest", requestInput(tripId));
    await say(other, requestId, "Hello");
    await call(traveler, "blockUser", { requestId });
    const r = await waitFor(
      () => getDoc(doc(other.db, `trip_requests/${requestId}`)),
      (s) => s.get("status") === "cancelled",
    );
    expect(r.get("closeReason")).toBe("closed");
    const conv = await getDoc(doc(other.db, `conversations/${requestId}`));
    expect(conv.get("state")).toBe("read_only");
    const refused = await say(other, requestId, "Why?").catch((e: unknown) => e);
    expect(String((refused as Error).message)).toContain("chat-closed");
    // The blocked person cannot see the block.
    await expect(getDoc(doc(other.db, `blocks/${traveler.uid}_${other.uid}`))).rejects.toMatchObject({
      code: "permission-denied",
    });
    await call(traveler, "unblockUser", { blockId: `${traveler.uid}_${other.uid}` });
  });
});
