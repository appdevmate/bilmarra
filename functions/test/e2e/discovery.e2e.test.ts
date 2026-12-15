/**
 * End-to-end test of Phase 3 discovery against the emulators, through the
 * real client SDK, the same way the app reads trips:
 * - seeded SAMPLE trips load and page (20 at a time) without duplicates;
 * - a place search split into chunks of 15 ids returns every match once;
 * - a guest can open a visible trip but not a cancelled one;
 * - a guest cannot favorite (the callable needs sign-in).
 *
 * Run: npm run test:e2e   (builds, then starts all emulators)
 */
import { deleteApp as deleteAdminApp, initializeApp as initAdmin, type App } from "firebase-admin/app";
import { GeoPoint, getFirestore as getAdminFirestore } from "firebase-admin/firestore";
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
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
  startAfter,
  Timestamp,
  where,
  type Firestore,
  type QueryConstraint,
  type QueryDocumentSnapshot,
} from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, httpsCallable, type Functions } from "firebase/functions";
import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { REGION } from "../../src/config";
import { AREA_NAMES, SAMPLE_PLACES, buildSampleTrips, type SampleTrip } from "../../src/sample/sample_data";

const host = "127.0.0.1";
const projectId = "demo-bilmarra";
let adminApp: App;
let app: FirebaseApp;
let firestore: Firestore;
let functions: Functions;
let trips: SampleTrip[];
const now = new Date();

beforeAll(async () => {
  process.env.FIRESTORE_EMULATOR_HOST ??= `${host}:8080`;
  adminApp = initAdmin({ projectId }, "e2e-admin");
  const db = getAdminFirestore(adminApp);
  // Same data as `npm run seed`, with times relative to now.
  trips = buildSampleTrips(now);
  const batch = db.batch();
  for (const p of SAMPLE_PLACES) {
    batch.set(db.collection("places").doc(p.id), {
      name: p.name,
      category: p.category,
      areaId: p.areaId,
      areaName: AREA_NAMES[p.areaId],
      point: new GeoPoint(p.point.lat, p.point.lng),
      isSample: true,
    });
  }
  for (const t of trips) {
    const { id, ...data } = t;
    batch.set(db.collection("trips").doc(id), {
      ...data,
      destination: { ...data.destination, point: new GeoPoint(data.destination.point.lat, data.destination.point.lng) },
    });
  }
  await batch.commit();

  app = initializeApp({ projectId, apiKey: "demo-api-key" }, "e2e-discovery");
  firestore = getFirestore(app);
  connectFirestoreEmulator(firestore, host, 8080);
  functions = getFunctions(app, REGION);
  connectFunctionsEmulator(functions, host, 5001);
});

afterAll(async () => {
  await deleteApp(app);
  await deleteAdminApp(adminApp);
});

const visibleNow = (): SampleTrip[] =>
  trips.filter((t) => (t.status === "published" || t.status === "active") && t.expectedReturnAt >= now);

/** Pages like FirestoreTripRepository: status in + expectedReturnAt >= now. */
async function pageAll(extra: QueryConstraint[]): Promise<string[]> {
  const ids: string[] = [];
  let last: QueryDocumentSnapshot | undefined;
  for (let guard = 0; guard < 20; guard++) {
    const parts: QueryConstraint[] = [
      where("status", "in", ["published", "active"]),
      where("expectedReturnAt", ">=", Timestamp.fromDate(now)),
      ...extra,
      orderBy("expectedReturnAt"),
      limit(20),
    ];
    if (last) parts.push(startAfter(last));
    const snap = await getDocs(query(collection(firestore, "trips"), ...parts));
    ids.push(...snap.docs.map((d) => d.id));
    if (snap.docs.length < 20) break;
    last = snap.docs[snap.docs.length - 1];
  }
  return ids;
}

describe("discovery (client SDK -> emulators, seeded sample data)", () => {
  it("a guest pages through every visible trip once, in order", async () => {
    const ids = await pageAll([]);
    const expected = visibleNow()
      .sort((a, b) => a.expectedReturnAt.getTime() - b.expectedReturnAt.getTime() || a.id.localeCompare(b.id))
      .map((t) => t.id);
    expect(expected.length).toBeGreaterThan(20); // more than one page
    expect(new Set(ids).size).toBe(ids.length);
    expect(ids).toEqual(expected);
  });

  it("a place search in two chunks returns every match once", async () => {
    // 18 sample places: ids split 15 + 3, like the app does for > 15 ids.
    const placeIds = SAMPLE_PLACES.map((p) => p.id).sort();
    expect(placeIds.length).toBeGreaterThan(15);
    const chunks = [placeIds.slice(0, 15), placeIds.slice(15)];
    const results = await Promise.all(chunks.map((c) => pageAll([where("destination.placeId", "in", c)])));
    const merged = results.flat();
    expect(new Set(merged).size).toBe(merged.length);
    expect(merged.sort()).toEqual(visibleNow().map((t) => t.id).sort());
  });

  it("the rules accept every other query the app makes", async () => {
    const sample = visibleNow()[0];
    const byCategory = await pageAll([where("category", "==", sample.category)]);
    expect(byCategory.sort()).toEqual(
      visibleNow()
        .filter((t) => t.category === sample.category)
        .map((t) => t.id)
        .sort(),
    );
    const byArea = await pageAll([where("startArea.id", "==", sample.startArea.id)]);
    expect(byArea).toContain(sample.id);
    const byTraveler = await pageAll([where("travelerId", "==", sample.travelerId)]);
    expect(byTraveler).toContain(sample.id);
    // Home "recently posted": newest first, the device drops ended trips.
    const newest = await getDocs(
      query(
        collection(firestore, "trips"),
        where("status", "in", ["published", "active"]),
        orderBy("createdAt", "desc"),
        limit(20),
      ),
    );
    expect(newest.docs.length).toBeGreaterThan(0);
    expect(newest.docs.length).toBeLessThanOrEqual(20);
    // Places catalog, as the app reads it.
    const places = await getDocs(query(collection(firestore, "places"), limit(100)));
    expect(places.size).toBe(SAMPLE_PLACES.length);
  });

  it("a guest can open a visible trip but not a cancelled one", async () => {
    const visible = visibleNow()[0];
    const snap = await getDoc(doc(firestore, `trips/${visible.id}`));
    expect(snap.exists()).toBe(true);
    // The public summary carries no contact details.
    const allowed = ["displayName", "photoPath", "ratingAvg", "ratingCount", "verificationLevel"];
    for (const key of Object.keys(snap.get("travelerSummary") as object)) {
      expect(allowed).toContain(key);
    }
    const cancelled = trips.find((t) => t.status === "cancelled");
    expect(cancelled).toBeDefined();
    await expect(getDoc(doc(firestore, `trips/${cancelled!.id}`))).rejects.toMatchObject({
      code: "permission-denied",
    });
  });

  it("a guest cannot favorite or report", async () => {
    await expect(
      httpsCallable(functions, "setFavorite")({ type: "destination", targetId: SAMPLE_PLACES[0].id, saved: true }),
    ).rejects.toMatchObject({ code: "functions/unauthenticated" });
    await expect(
      httpsCallable(functions, "reportContent")({ targetType: "trip", targetId: visibleNow()[0].id, reason: "scam" }),
    ).rejects.toMatchObject({ code: "functions/unauthenticated" });
  });
});
