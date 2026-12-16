/**
 * Bilmarra callable Cloud Functions (2nd gen).
 * Emulator only until the owner approves a real Firebase project and Blaze.
 *
 * App Check is enforced in real projects. The Functions emulator does not
 * verify App Check tokens, so enforcement is off there.
 */
import { CallableOptions, onCall } from "firebase-functions/https";
import { setGlobalOptions } from "firebase-functions/options";
import { onDocumentWritten } from "firebase-functions/firestore";
import { onSchedule } from "firebase-functions/scheduler";

import { deleteMyAccountHandler } from "./account";
import { REGION, isEmulator } from "./config";
import { reportContentHandler, setFavoriteHandler } from "./discovery";
import { createProfileHandler, refreshVerificationHandler } from "./profile";
import { buildPublicTrip } from "./public_trip";
import {
  cancelTripHandler,
  completeTripHandler,
  publishTripHandler,
  runTripLifecycle,
  syncTravelerTrips,
  updateTripHandler,
} from "./trips";
import { db } from "./firebase";

setGlobalOptions({ region: REGION, maxInstances: 10 });

const callableOptions: CallableOptions = {
  enforceAppCheck: !isEmulator(),
};

export const createProfile = onCall(callableOptions, createProfileHandler);
export const refreshVerification = onCall(callableOptions, refreshVerificationHandler);
export const deleteMyAccount = onCall(callableOptions, (request) => deleteMyAccountHandler(request));
export const setFavorite = onCall(callableOptions, setFavoriteHandler);
export const reportContent = onCall(callableOptions, reportContentHandler);

// Phase 4: trips (docs/adr/0007).
export const publishTrip = onCall(callableOptions, (request) => publishTripHandler(request));
export const updateTrip = onCall(callableOptions, (request) => updateTripHandler(request));
export const cancelTrip = onCall(callableOptions, (request) => cancelTripHandler(request));
export const completeTrip = onCall(callableOptions, (request) => completeTripHandler(request));

/**
 * Scheduled trip job. On a real project this uses Cloud Scheduler (needs
 * the Blaze plan). The emulator does not run schedules by itself: use
 * `npm --prefix functions run tick` while the emulators run.
 */
export const tripLifecycle = onSchedule(
  { schedule: "every 15 minutes", timeZone: "Asia/Qatar" },
  async () => {
    await runTripLifecycle();
  },
);

/** The only writer of trips_public (guest copy, decision D3). */
export const onTripWritten = onDocumentWritten("trips/{tripId}", async (event) => {
  const ref = db().collection("trips_public").doc(event.params.tripId);
  // Read the trip again instead of using the event's copy: triggers can
  // arrive late or out of order, and the copy must match the latest trip.
  const latest = await db().collection("trips").doc(event.params.tripId).get();
  const copy = buildPublicTrip(latest.data());
  if (copy) {
    await ref.set(copy);
  } else {
    await ref.delete();
  }
});

/** Keeps the traveler summary on trips fresh; cancels trips on suspension. */
export const onUserProfileWritten = onDocumentWritten("users/{uid}", async (event) => {
  await syncTravelerTrips(
    event.params.uid,
    event.data?.before?.data(),
    event.data?.after?.data(),
  );
});
