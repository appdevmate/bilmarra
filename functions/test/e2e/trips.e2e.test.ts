/**
 * End-to-end test of Phase 4 trip publishing through the real client SDK
 * and the callables + triggers running in the Functions emulator:
 * - a user with a phone and a profile publishes a trip;
 * - the onTripWritten trigger writes the rounded guest copy;
 * - the owner sees it in My trips; others see it in search;
 * - the app cannot write a trip or its status itself;
 * - cancel removes the guest copy; the owner still sees the cancelled trip.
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
  Timestamp,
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
let adminApp: App;
let ownerApp: FirebaseApp;
let guestApp: FirebaseApp;
let ownerDb: Firestore;
let guestDb: Firestore;
let functions: Functions;
let ownerUid: string;

async function waitFor(check: () => Promise<boolean>, what: string): Promise<void> {
  for (let i = 0; i < 50; i++) {
    // A guest read of a copy that is not written yet is refused by the
    // rules (missing docs fail the status check): treat it as "not yet".
    if (await check().catch(() => false)) return;
    await new Promise((r) => setTimeout(r, 200));
  }
  throw new Error(`Timed out waiting for ${what}`);
}

beforeAll(async () => {
  process.env.FIRESTORE_EMULATOR_HOST ??= `${host}:8080`;
  process.env.FIREBASE_AUTH_EMULATOR_HOST ??= `${host}:9099`;
  adminApp = initAdmin({ projectId }, "e2e-trips-admin");
  await getAdminFirestore(adminApp).doc("places/e2e_mall").set({
    name: { ar: "مول الاختبار", en: "Test Mall" },
    category: "malls",
    areaId: "doha",
    areaName: { ar: "الدوحة", en: "Doha" },
    point: new GeoPoint(25.3, 51.5),
    isSample: true,
  });
  // A phone number on the Auth account (the app adds it with an SMS code).
  const email = `e2e-traveler-${Date.now()}@example.com`;
  const user = await getAdminAuth(adminApp).createUser({
    email,
    password: "Str0ng-pass!",
    phoneNumber: `+9745${String(Date.now()).slice(-7)}`,
  });
  ownerUid = user.uid;

  ownerApp = initializeApp({ projectId, apiKey: "demo-api-key" }, "e2e-trips-owner");
  const auth = getAuth(ownerApp);
  connectAuthEmulator(auth, `http://${host}:9099`, { disableWarnings: true });
  await signInWithEmailAndPassword(auth, email, "Str0ng-pass!");
  ownerDb = getFirestore(ownerApp);
  connectFirestoreEmulator(ownerDb, host, 8080);
  functions = getFunctions(ownerApp, REGION);
  connectFunctionsEmulator(functions, host, 5001);

  guestApp = initializeApp({ projectId, apiKey: "demo-api-key" }, "e2e-trips-guest");
  guestDb = getFirestore(guestApp);
  connectFirestoreEmulator(guestDb, host, 8080);

  await httpsCallable(functions, "createProfile")({
    displayName: "E2E Traveler",
    city: "doha",
    preferredLanguage: "en",
    bio: null,
    ageConfirmed18: true,
    acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
  });
});

afterAll(async () => {
  // Leave the shared emulator as the other e2e files expect it.
  const admin = getAdminFirestore(adminApp);
  await admin.doc("places/e2e_mall").delete();
  const left = await admin.collection("trips").where("travelerId", "==", ownerUid).get();
  for (const d of left.docs) {
    await d.ref.delete();
    await admin.doc(`trips_public/${d.id}`).delete();
  }
  await deleteApp(ownerApp);
  await deleteApp(guestApp);
  await deleteAdminApp(adminApp);
});

describe("trip publishing (client SDK -> callables + triggers)", () => {
  it("publish, guest copy, My trips, no client writes, cancel", async () => {
    const departure = Math.ceil((Date.now() + 2 * HOUR) / 60000) * 60000 + 17 * 60000;
    const result = await httpsCallable<unknown, { tripId: string }>(functions, "publishTrip")({
      placeId: "e2e_mall",
      category: "malls",
      departureAt: departure,
      expectedReturnAt: departure + 90 * 60000,
      startAreaId: "doha",
      deliveryMethods: ["meetPublic"],
      capacity: { maxRequests: 2, smallItemsOnly: true, noFragile: true, maxWeightKg: null },
      minServiceFeeQar: 20,
      notes: "Small bags only.",
    });
    const tripId = result.data.tripId;

    // Signed-in owner reads the exact trip.
    const trip = await getDoc(doc(ownerDb, `trips/${tripId}`));
    expect(trip.get("status")).toBe("published");
    expect((trip.get("departureAt") as Timestamp).toMillis()).toBe(departure);
    expect(trip.get("travelerSummary.displayName")).toBe("E2E Traveler");

    // The trigger writes the rounded guest copy, without notes.
    const copyRef = doc(guestDb, `trips_public/${tripId}`);
    await waitFor(async () => (await getDoc(copyRef)).exists(), "the guest copy");
    const copy = await getDoc(copyRef);
    expect((copy.get("departureAt") as Timestamp).toDate().getUTCMinutes()).toBe(0);
    expect(copy.get("notes")).toBeUndefined();
    await expect(getDoc(doc(guestDb, `trips/${tripId}`))).rejects.toMatchObject({ code: "permission-denied" });

    // The app can never write the trip or its status.
    await expect(updateDoc(doc(ownerDb, `trips/${tripId}`), { status: "completed" })).rejects.toMatchObject({
      code: "permission-denied",
    });

    // Cancel: the guest copy goes; the owner still sees it in My trips.
    await httpsCallable(functions, "cancelTrip")({ tripId });
    await waitFor(
      async () => {
        try {
          return !(await getDoc(copyRef)).exists();
        } catch {
          return true; // a hidden copy is also refused
        }
      },
      "the guest copy to go",
    );
    const mine = await getDocs(
      query(
        collection(ownerDb, "trips"),
        where("travelerId", "==", ownerUid),
        orderBy("departureAt", "desc"),
        limit(20),
      ),
    );
    expect(mine.docs.map((d) => `${d.id}:${String(d.get("status"))}`)).toContain(`${tripId}:cancelled`);
  });

  it("refuses international trips and unknown keys", async () => {
    const departure = Date.now() + 3 * HOUR;
    const base = {
      placeId: "e2e_mall",
      category: "malls",
      departureAt: departure,
      expectedReturnAt: departure + HOUR,
      startAreaId: "doha",
      deliveryMethods: ["meetPublic"],
      capacity: { maxRequests: 1, smallItemsOnly: false, noFragile: false, maxWeightKg: null },
      minServiceFeeQar: 0,
      notes: null,
    };
    await expect(httpsCallable(functions, "publishTrip")({ ...base, isInternational: true })).rejects.toMatchObject({
      code: "functions/failed-precondition",
    });
    await expect(httpsCallable(functions, "publishTrip")({ ...base, status: "active" })).rejects.toMatchObject({
      code: "functions/invalid-argument",
    });
  });

  it("publish shows in search for others; edits and expiry reach the guest copy", async () => {
    const departure = Date.now() + 3 * HOUR + 7 * 60000;
    const base = {
      placeId: "e2e_mall",
      category: "malls",
      departureAt: departure,
      expectedReturnAt: departure + 40 * 60000,
      startAreaId: "doha",
      deliveryMethods: ["meetPublic"],
      capacity: { maxRequests: 1, smallItemsOnly: false, noFragile: false, maxWeightKg: null },
      minServiceFeeQar: 10,
      notes: null,
    };
    const { data } = await httpsCallable<unknown, { tripId: string }>(functions, "publishTrip")(base);
    const tripId = data.tripId;

    // Another signed-in user finds it with the real search query on trips.
    const otherEmail = `e2e-other-${Date.now()}@example.com`;
    // Exact times need a confirmed phone and a profile (Phase 10, D4).
    const other = await getAdminAuth(adminApp).createUser({
      email: otherEmail,
      password: "Str0ng-pass!",
      phoneNumber: `+9747${String(Date.now()).slice(-7)}`,
    });
    await getAdminFirestore(adminApp).doc(`users/${other.uid}`).set({ displayName: "Other" });
    const otherApp = initializeApp({ projectId, apiKey: "demo-api-key" }, "e2e-trips-other");
    const otherAuth = getAuth(otherApp);
    connectAuthEmulator(otherAuth, `http://${host}:9099`, { disableWarnings: true });
    await signInWithEmailAndPassword(otherAuth, otherEmail, "Str0ng-pass!");
    const otherDb = getFirestore(otherApp);
    connectFirestoreEmulator(otherDb, host, 8080);
    const search = (db: Firestore, name: string): ReturnType<typeof getDocs> =>
      getDocs(
        query(
          collection(db, name),
          where("status", "in", ["published", "active"]),
          where("expectedReturnAt", ">=", Timestamp.now()),
          orderBy("expectedReturnAt"),
          limit(20),
        ),
      );
    try {
      expect((await search(otherDb, "trips")).docs.map((d) => d.id)).toContain(tripId);
    } finally {
      await deleteApp(otherApp);
    }

    // A guest finds the copy; its return time is rounded UP to the hour.
    const copyRef = doc(guestDb, `trips_public/${tripId}`);
    await waitFor(async () => (await search(guestDb, "trips_public")).docs.some((d) => d.id === tripId), "guest search");
    const ret = (await getDoc(copyRef)).get("expectedReturnAt") as Timestamp;
    expect(ret.toMillis() % HOUR).toBe(0);
    expect(ret.toMillis()).toBeGreaterThanOrEqual(base.expectedReturnAt);

    // An edit reaches the copy.
    await httpsCallable(functions, "updateTrip")({ tripId, ...base, minServiceFeeQar: 55 });
    await waitFor(async () => (await getDoc(copyRef)).get("minServiceFeeQar") === 55, "the edited copy");

    // The job expiring the trip (done here by the server) removes the copy.
    await getAdminFirestore(adminApp).doc(`trips/${tripId}`).update({ status: "expired" });
    await waitFor(
      async () => {
        try {
          return !(await getDoc(copyRef)).exists();
        } catch {
          return true;
        }
      },
      "the expired copy to go",
    );
  });
});
