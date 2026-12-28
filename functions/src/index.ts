/**
 * Bilmarra callable Cloud Functions (2nd gen).
 * Emulator only until the owner approves a real Firebase project and Blaze.
 *
 * App Check is enforced in real projects. The Functions emulator does not
 * verify App Check tokens, so enforcement is off there.
 */
import { CallableOptions, onCall } from "firebase-functions/https";
import { setGlobalOptions } from "firebase-functions/options";
import { onDocumentCreated, onDocumentWritten } from "firebase-functions/firestore";
import { onSchedule } from "firebase-functions/scheduler";

import { deleteMyAccountHandler } from "./account";
import { REGION, isEmulator } from "./config";
import { reportContentHandler, setFavoriteHandler } from "./discovery";
import { ORDER_CODE_SECRET } from "./delivery_code";
import {
  addDisputeStatementHandler,
  advanceOrderHandler,
  agreeMeetingPointHandler,
  cancelOrderHandler,
  confirmReceiptHandler,
  createDeliveryCodeHandler,
  openDisputeHandler,
  resolveDisputeHandler,
  runOrderLifecycle,
  setMeetingPointHandler,
  submitDeliveryCodeHandler,
  withdrawDisputeHandler,
} from "./orders";
import { runJobs } from "./jobs";
import { getInviteCodeHandler } from "./invites";
import { pushChatMessage, pushNotification, registerDeviceHandler, unregisterDeviceHandler } from "./push";
import { runNotificationCleanup, runReminders, sendTripAlerts, syncAlertFlag } from "./reminders";
import { moderateReviewHandler, runReviewPublishing, submitReviewHandler, syncReviewSummaries } from "./reviews";
import { runDailyTrust, trustOnProfileChange } from "./trust";
import {
  blockUserHandler,
  markConversationReadHandler,
  sendMessageHandler,
  sharePhoneHandler,
  stopSharingPhoneHandler,
  unblockUserHandler,
} from "./chat";
import { createProfileHandler, refreshVerificationHandler, setProfilePhotoHandler } from "./profile";
import {
  acceptOfferHandler,
  cancelRequestHandler,
  createRequestHandler,
  declineRequestHandler,
  makeOfferHandler,
  markRequestSeenHandler,
  runRequestLifecycle,
  syncTripRequests,
  syncUserRequests,
} from "./requests";
import {
  cancelTripHandler,
  completeTripHandler,
  publishTripHandler,
  runTripLifecycle,
  syncPublicTrip,
  syncTravelerTrips,
  updateTripHandler,
} from "./trips";

setGlobalOptions({ region: REGION, maxInstances: 10 });

const callableOptions: CallableOptions = {
  enforceAppCheck: !isEmulator(),
};

/**
 * Callables that make or check a delivery code need its secret. The
 * emulator uses a labelled test value (delivery_code.ts).
 */
const codeOptions: CallableOptions = {
  ...callableOptions,
  secrets: isEmulator() ? [] : [ORDER_CODE_SECRET],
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

// Phase 5: item requests and fee agreement (docs/adr/0008).
export const createRequest = onCall(callableOptions, (request) => createRequestHandler(request));
export const makeOffer = onCall(callableOptions, (request) => makeOfferHandler(request));
export const acceptOffer = onCall(callableOptions, (request) => acceptOfferHandler(request));
export const declineRequest = onCall(callableOptions, (request) => declineRequestHandler(request));
export const cancelRequest = onCall(callableOptions, (request) => cancelRequestHandler(request));
export const markRequestSeen = onCall(callableOptions, (request) => markRequestSeenHandler(request));

// Phase 6: chat (docs/adr/0009). Same callable options (App Check outside
// the emulator).
export const sendMessage = onCall(codeOptions, (request) => sendMessageHandler(request));
export const markConversationRead = onCall(callableOptions, (request) => markConversationReadHandler(request));
export const sharePhone = onCall(callableOptions, (request) => sharePhoneHandler(request));
export const stopSharingPhone = onCall(callableOptions, (request) => stopSharingPhoneHandler(request));
export const blockUser = onCall(callableOptions, (request) => blockUserHandler(request));
export const unblockUser = onCall(callableOptions, (request) => unblockUserHandler(request));
export const setProfilePhoto = onCall(callableOptions, (request) => setProfilePhotoHandler(request));

// Phase 7: orders and delivery (docs/adr/0010, docs/order-state-machine.md).
export const advanceOrder = onCall(callableOptions, (request) => advanceOrderHandler(request));
export const cancelOrder = onCall(callableOptions, (request) => cancelOrderHandler(request));
export const setMeetingPoint = onCall(codeOptions, (request) => setMeetingPointHandler(request));
export const agreeMeetingPoint = onCall(callableOptions, (request) => agreeMeetingPointHandler(request));
export const createDeliveryCode = onCall(codeOptions, (request) => createDeliveryCodeHandler(request));
export const submitDeliveryCode = onCall(codeOptions, (request) => submitDeliveryCodeHandler(request));
export const confirmReceipt = onCall(callableOptions, (request) => confirmReceiptHandler(request));
export const openDispute = onCall(callableOptions, (request) => openDisputeHandler(request));
export const withdrawDispute = onCall(callableOptions, (request) => withdrawDisputeHandler(request));
export const addDisputeStatement = onCall(callableOptions, (request) => addDisputeStatementHandler(request));
export const resolveDispute = onCall(callableOptions, (request) => resolveDisputeHandler(request));

// Phase 8: reviews, notifications, invites (docs/adr/0011, 0012).
export const submitReview = onCall(callableOptions, (request) => submitReviewHandler(request));
export const moderateReview = onCall(callableOptions, (request) => moderateReviewHandler(request));
export const registerDevice = onCall(callableOptions, (request) => registerDeviceHandler(request));
export const unregisterDevice = onCall(callableOptions, (request) => unregisterDeviceHandler(request));
export const getInviteCode = onCall(callableOptions, (request) => getInviteCodeHandler(request));

/** Sends the push of a new list entry. */
export const onNotificationCreated = onDocumentCreated("notifications/{id}", async (event) => {
  await pushNotification(event.params.id);
});

/** Chat messages: push only, no list entry. */
export const onMessageCreated = onDocumentCreated("conversations/{requestId}/messages/{messageId}", async (event) => {
  await pushChatMessage(event.params.requestId, event.params.messageId, event.data?.data());
});

/** Trip alerts: only for a new trip, never for an edit. */
export const onTripCreated = onDocumentCreated("trips/{tripId}", async (event) => {
  await sendTripAlerts(event.params.tripId);
});

export const onUserPrivateWritten = onDocumentWritten("user_private/{uid}", async (event) => {
  await syncAlertFlag(event.params.uid, event.data?.before?.data(), event.data?.after?.data());
});

/** The default of 60 seconds is too short for a job with many documents. */
const jobOptions = { timeZone: "Asia/Qatar", timeoutSeconds: 540 } as const;

/** Once a day: the trusted traveler badge (time-based conditions). */
export const dailyTrust = onSchedule({ ...jobOptions, schedule: "every day 03:00" }, async () => {
  await runDailyTrust();
});

/**
 * Scheduled trip job. On a real project this uses Cloud Scheduler (needs
 * the Blaze plan). The emulator does not run schedules by itself: use
 * `npm --prefix functions run tick` while the emulators run.
 */
export const tripLifecycle = onSchedule(
  { ...jobOptions, schedule: "every 15 minutes" },
  () => runJobs([() => runTripLifecycle(), () => runRequestLifecycle(), () => runOrderLifecycle()]),
);

/** Phase 8: apart from tripLifecycle, so a long run there delays no reminder. */
export const notificationLifecycle = onSchedule({ ...jobOptions, schedule: "every 15 minutes" }, () =>
  runJobs([() => runReminders(), () => runReviewPublishing(), () => runNotificationCleanup()]),
);

/**
 * The only writer of trips_public (guest copy, decision D3). Also closes
 * the trip's requests when it ends or becomes full (Phase 5).
 */
export const onTripWritten = onDocumentWritten("trips/{tripId}", async (event) => {
  // Read the trip again (in a transaction) instead of using the event's
  // copy: triggers can arrive late or out of order.
  await syncPublicTrip(event.params.tripId);
  await syncTripRequests(event.params.tripId);
});

/**
 * Keeps the person summaries on trips and requests fresh; cancels trips and
 * requests on suspension.
 */
export const onUserProfileWritten = onDocumentWritten("users/{uid}", async (event) => {
  const before = event.data?.before?.data();
  const after = event.data?.after?.data();
  await syncTravelerTrips(event.params.uid, before, after);
  await syncUserRequests(event.params.uid, before, after);
  await syncReviewSummaries(event.params.uid, before, after);
  await trustOnProfileChange(event.params.uid, before, after);
});
