/**
 * End-to-end test of Phase 5 requests through the real client SDK and the
 * callables + triggers running in the Functions emulator:
 * - a customer asks a traveler to bring an item (offer 1 = suggested fee);
 * - the traveler counters, the customer accepts: the agreed fee is
 *   recorded by the backend and the trip's accepted count goes up;
 * - the app cannot write a request, an offer or the agreed fee itself;
 * - a stranger cannot read the request;
 * - on a 1-place trip a second customer is refused once the place is taken.
 *
 * Run: npm run test:e2e   (builds, then starts all emulators)
 */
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
  updateDoc,
  where,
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
  const email = `e2e-req-${name}-${stamp}@example.com`;
  const user = await getAdminAuth(adminApp).createUser({
    email,
    password: "Str0ng-pass!",
    phoneNumber: `+9746${n}${stamp}`,
  });
  const app = initializeApp({ projectId, apiKey: "demo-api-key" }, `e2e-req-${name}`);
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
    placeId: "e2e_req_mall",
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
  adminApp = initAdmin({ projectId }, "e2e-req-admin");
  await getAdminFirestore(adminApp).doc("places/e2e_req_mall").set({
    name: { ar: "مول", en: "Request Mall" },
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
  await admin.doc("places/e2e_req_mall").delete();
  for (const p of people) {
    for (const field of ["customerId", "travelerId"]) {
      const left = await admin.collection("trip_requests").where(field, "==", p.uid).get();
      for (const d of left.docs) await admin.recursiveDelete(d.ref);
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

describe("requests (client SDK -> callables + triggers)", () => {
  it("ask, counter, accept: the agreed fee is recorded only by the backend", async () => {
    const tripId = await publish(traveler, 2);
    const { requestId } = await call<{ requestId: string }>(customer, "createRequest", requestInput(tripId));

    // The traveler sees it in Received (the app's query shape).
    const received = await getDocs(
      query(
        collection(traveler.db, "trip_requests"),
        where("travelerId", "==", traveler.uid),
        orderBy("updatedAt", "desc"),
        limit(20),
      ),
    );
    expect(received.docs.map((d) => d.id)).toContain(requestId);

    // Neither side can write the request, an offer or the agreed fee.
    await expect(updateDoc(doc(customer.db, `trip_requests/${requestId}`), { agreedFeeQar: 1 })).rejects.toMatchObject({
      code: "permission-denied",
    });
    await expect(updateDoc(doc(traveler.db, `trips/${tripId}`), { acceptedRequests: 0 })).rejects.toMatchObject({
      code: "permission-denied",
    });
    // A stranger cannot read it.
    await expect(getDoc(doc(other.db, `trip_requests/${requestId}`))).rejects.toMatchObject({
      code: "permission-denied",
    });

    await call(traveler, "markRequestSeen", { requestId });
    let snap = await getDoc(doc(customer.db, `trip_requests/${requestId}`));
    expect(snap.get("status")).toBe("reviewing");

    await call(traveler, "makeOffer", { requestId, feeQar: 15, replacesOfferId: snap.get("openOfferId") as string });
    snap = await getDoc(doc(customer.db, `trip_requests/${requestId}`));
    expect(snap.get("status")).toBe("negotiating");
    expect(snap.get("agreedFeeQar")).toBeNull();

    await expect(
      call(customer, "acceptOffer", { requestId, offerId: snap.get("openOfferId") as string, feeQar: 15 }),
    ).resolves.toEqual({ status: "quote_accepted", agreedFeeQar: 15 });

    snap = await getDoc(doc(customer.db, `trip_requests/${requestId}`));
    expect(snap.get("status")).toBe("quote_accepted");
    expect(snap.get("agreedFeeQar")).toBe(15);
    const trip = await getDoc(doc(traveler.db, `trips/${tripId}`));
    expect(trip.get("acceptedRequests")).toBe(1);

    const history = await getDocs(
      query(collection(customer.db, `trip_requests/${requestId}/offers`), orderBy("createdAt"), limit(20)),
    );
    expect(history.docs.map((d): unknown[] => [d.get("feeQar"), d.get("status")])).toEqual([
      [10, "countered"],
      [15, "accepted"],
    ]);
  });

  it("a 1-place trip: once the place is taken, the second customer is refused", async () => {
    const tripId = await publish(traveler, 1);
    const { requestId } = await call<{ requestId: string }>(customer, "createRequest", requestInput(tripId));
    const snap = await getDoc(doc(traveler.db, `trip_requests/${requestId}`));
    await call(traveler, "acceptOffer", { requestId, offerId: snap.get("openOfferId") as string, feeQar: 10 });
    const refused = await call(other, "createRequest", requestInput(tripId)).catch((e: unknown) => e);
    expect(refused).toMatchObject({ code: "functions/failed-precondition" });
    expect(String((refused as Error).message)).toContain("trip-full");
  });

  it("a cancelled trip cancels its requests through the trigger", async () => {
    const tripId = await publish(traveler, 3);
    const { requestId } = await call<{ requestId: string }>(other, "createRequest", requestInput(tripId));
    await call(traveler, "cancelTrip", { tripId });
    for (let i = 0; i < 50; i++) {
      const s = await getDoc(doc(other.db, `trip_requests/${requestId}`));
      if (s.get("status") === "cancelled") {
        expect(s.get("closeReason")).toBe("trip_cancelled");
        return;
      }
      await new Promise((r) => setTimeout(r, 200));
    }
    throw new Error("request was not cancelled by the trip trigger");
  });
});
