// Seeds the LOCAL EMULATOR (never a real project):
// - app_settings/public (policy versions and safety flags)
// - SAMPLE places, sample traveler profiles and 40 sample trips (Phase 3),
//   all marked isSample: true. Times are relative to now: run it again to
//   refresh the trips (same ids, overwritten).
// Usage (emulators running): npm --prefix functions run seed
import { initializeApp } from "firebase-admin/app";
import { GeoPoint, getFirestore } from "firebase-admin/firestore";

import {
  AREA_NAMES,
  SAMPLE_PLACES,
  buildSampleTrips,
  sampleTravelerProfiles,
} from "../lib/sample/sample_data.js";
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
    privacy: "2026-12-15-draft",
    guidelines: "2026-12-15-draft",
  },
  internationalTripsEnabled: false,
  restrictedCategoriesEnabled: false,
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
  batch.set(db.collection("trips").doc(id), {
    ...data,
    destination: { ...data.destination, point: geo(data.destination.point) },
  });
}
await batch.commit();
console.log(
  `Seeded app_settings/public, ${SAMPLE_PLACES.length} places, ` +
    `${Object.keys(sampleTravelerProfiles(now)).length} sample travelers and ` +
    `${trips.length} sample trips in ${projectId} (emulator)`,
);
