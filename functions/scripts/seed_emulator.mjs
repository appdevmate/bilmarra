// Seeds the LOCAL EMULATOR (never a real project):
// - app_settings/public (policy versions and safety flags)
// - SAMPLE places, sample traveler profiles and 40 sample trips (Phase 3)
//   with their guest copies in trips_public (Phase 4),
//   all marked isSample: true. Times are relative to now: run it again to
//   refresh the trips (same ids, overwritten).
// Usage (emulators running): npm --prefix functions run seed
import { initializeApp } from "firebase-admin/app";
import { GeoPoint, getFirestore } from "firebase-admin/firestore";

import {
  AREA_NAMES,
  SAMPLE_PLACES,
  buildSampleReviews,
  buildSampleTrips,
  sampleTravelerProfiles,
} from "../lib/sample/sample_data.js";
import { buildPublicTrip } from "../lib/public_trip.js";
import { hasContactInfo } from "../lib/validation.js";

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
}
const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
if (!projectId.startsWith("demo-")) {
  console.error(`Refusing to seed non-demo project ${projectId}`);
  process.exit(1);
}

initializeApp({ projectId });
const db = getFirestore();
const now = new Date();

await db.doc("app_settings/public").set({
  policyVersions: {
    terms: "2026-12-15-draft",
    privacy: "2026-12-31-draft",
    guidelines: "2026-12-15-draft",
  },
  internationalTripsEnabled: false,
  restrictedCategoriesEnabled: false,
  referralEnabled: true,
});

const geo = (p) => new GeoPoint(p.lat, p.lng);
const batch = db.batch();
for (const place of SAMPLE_PLACES) {
  batch.set(db.collection("places").doc(place.id), {
    name: place.name,
    category: place.category,
    areaId: place.areaId,
    areaName: AREA_NAMES[place.areaId],
    point: geo(place.point),
    isSample: true,
  });
}
for (const [id, profile] of Object.entries(sampleTravelerProfiles(now))) {
  batch.set(db.collection("users").doc(id), profile);
}
for (const [id, review] of Object.entries(buildSampleReviews(now))) {
  batch.set(db.collection("reviews").doc(id), review);
}
const trips = buildSampleTrips(now);
for (const trip of trips) {
  // Guest-visible text must pass the same contact-details check as profiles.
  for (const text of [trip.notes, trip.destination.name.ar, trip.destination.name.en]) {
    if (text && hasContactInfo(text)) {
      console.error(`Sample text with contact details in ${trip.id}`);
      process.exit(1);
    }
  }
  const { id, ...data } = trip;
  const doc = {
    ...data,
    destination: { ...data.destination, point: geo(data.destination.point) },
  };
  batch.set(db.collection("trips").doc(id), doc);
  // Guest copy (Phase 4, D3). The onTripWritten trigger writes the same
  // when the functions emulator runs; this keeps guests working without it.
  const publicCopy = buildPublicTrip(doc);
  if (publicCopy) batch.set(db.collection("trips_public").doc(id), publicCopy);
  else batch.delete(db.collection("trips_public").doc(id));
}
await batch.commit();
console.log(
  `Seeded app_settings/public, ${SAMPLE_PLACES.length} places, ` +
    `${Object.keys(sampleTravelerProfiles(now)).length} sample travelers and ` +
    `${trips.length} sample trips in ${projectId} (emulator)`,
);
