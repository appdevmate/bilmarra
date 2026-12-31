/**
 * Bilmarra callable Cloud Functions (2nd gen).
 * Emulator only until the owner approves a real Firebase project and Blaze.
 *
 * App Check is enforced in real projects. The Functions emulator does not
 * verify App Check tokens, so enforcement is off there.
 */
import { CallableFunction, CallableOptions, onCall } from "firebase-functions/https";
import { setGlobalOptions } from "firebase-functions/options";
import { onDocumentCreated, onDocumentWritten } from "firebase-functions/firestore";
import { onSchedule } from "firebase-functions/scheduler";

import { deleteMyAccountHandler } from "./account";
import { ADMIN_HANDLERS } from "./admin";
import { cleanUpSuspended, runSuspensionCleanup } from "./suspension";
import { copyDisputeEvidence, copyReportEvidence, runEvidenceCleanup } from "./evidence";
import { requestIdentityCheckHandler } from "./identity";
import { createSupportRequestHandler, replySupportHandler } from "./support";
import { REGION, isEmulator } from "./config";
import { reportContentHandler, setFavoriteHandler } from "./discovery";
import {
  addDisputeStatementHandler,
  advanceOrderHandler,
  agreeMeetingPointHandler,
  cancelOrderHandler,
  confirmReceiptHandler,
  createDeliveryCodeHandler,
  openDisputeHandler,
  runOrderLifecycle,
  setMeetingPointHandler,
  submitDeliveryCodeHandler,
  withdrawDisputeHandler,
} from "./orders";
import { runJobs } from "./jobs";
import { getInviteCodeHandler } from "./invites";
import { pushChatMessage, pushNotification, registerDeviceHandler, unregisterDeviceHandler } from "./push";
import { runNotificationCleanup, runReminders, sendTripAlerts, syncAlertFlag } from "./reminders";
import { runReviewPublishing, submitReviewHandler, syncReviewSummaries } from "./reviews";
import { evaluateTrust, runDailyTrust, trustOnProfileChange } from "./trust";
import {
  blockUserHandler,
  markConversationReadHandler,
  sendMessageHandler,
  sharePhoneHandler,
  stopSharingPhoneHandler,
  unblockUserHandler,
} from "./chat";
import { countingRefusals, runSafetySignals } from "./signals";
import {
  createProfileHandler,
  refreshVerificationHandler,
  removeProfilePhotoHandler,
  setProfilePhotoHandler,
  updateProfileHandler,
} from "./profile";
import { runRejoinCleanup } from "./rejoin";
import { runRetention } from "./retention";
import { ID_HASH_SECRET, ORDER_CODE_SECRET } from "./secrets";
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

/** Callables that check or write a blocked phone or email, or a report id. */
const idOptions: CallableOptions = {
  ...callableOptions,
  secrets: isEmulator() ? [] : [ID_HASH_SECRET],
};

export const createProfile = onCall(idOptions, countingRefusals(createProfileHandler));
export const updateProfile = onCall(callableOptions, countingRefusals(updateProfileHandler));
export const removeProfilePhoto = onCall(callableOptions, (request) => removeProfilePhotoHandler(request));
export const refreshVerification = onCall(idOptions, refreshVerificationHandler);
export const deleteMyAccount = onCall(idOptions, (request) => deleteMyAccountHandler(request));
export const setFavorite = onCall(callableOptions, setFavoriteHandler);
export const reportContent = onCall(idOptions, reportContentHandler);

// Phase 4: trips (docs/adr/0007).
export const publishTrip = onCall(idOptions, countingRefusals(publishTripHandler));
export const updateTrip = onCall(callableOptions, countingRefusals(updateTripHandler));
export const cancelTrip = onCall(callableOptions, (request) => cancelTripHandler(request));
export const completeTrip = onCall(callableOptions, (request) => completeTripHandler(request));

// Phase 5: item requests and fee agreement (docs/adr/0008).
export const createRequest = onCall(idOptions, countingRefusals(createRequestHandler));
export const makeOffer = onCall(callableOptions, countingRefusals(makeOfferHandler));
export const acceptOffer = onCall(callableOptions, (request) => acceptOfferHandler(request));
export const declineRequest = onCall(callableOptions, (request) => declineRequestHandler(request));
export const cancelRequest = onCall(callableOptions, (request) => cancelRequestHandler(request));
export const markRequestSeen = onCall(callableOptions, (request) => markRequestSeenHandler(request));

// Phase 6: chat (docs/adr/0009). Same callable options (App Check outside
// the emulator).
export const sendMessage = onCall(codeOptions, countingRefusals(sendMessageHandler));
export const markConversationRead = onCall(callableOptions, (request) => markConversationReadHandler(request));
export const sharePhone = onCall(callableOptions, (request) => sharePhoneHandler(request));
export const stopSharingPhone = onCall(callableOptions, (request) => stopSharingPhoneHandler(request));
export const blockUser = onCall(callableOptions, (request) => blockUserHandler(request));
export const unblockUser = onCall(callableOptions, (request) => unblockUserHandler(request));
export const setProfilePhoto = onCall(callableOptions, (request) => setProfilePhotoHandler(request));

// Phase 7: orders and delivery (docs/adr/0010, docs/order-state-machine.md).
export const advanceOrder = onCall(callableOptions, (request) => advanceOrderHandler(request));
export const cancelOrder = onCall(callableOptions, (request) => cancelOrderHandler(request));
export const setMeetingPoint = onCall(codeOptions, countingRefusals(setMeetingPointHandler));
export const agreeMeetingPoint = onCall(callableOptions, (request) => agreeMeetingPointHandler(request));
export const createDeliveryCode = onCall(codeOptions, (request) => createDeliveryCodeHandler(request));
export const submitDeliveryCode = onCall(codeOptions, (request) => submitDeliveryCodeHandler(request));
export const confirmReceipt = onCall(callableOptions, (request) => confirmReceiptHandler(request));
export const openDispute = onCall(callableOptions, (request) => openDisputeHandler(request));
export const withdrawDispute = onCall(callableOptions, (request) => withdrawDisputeHandler(request));
export const addDisputeStatement = onCall(callableOptions, (request) => addDisputeStatementHandler(request));

// Phase 8: reviews, notifications, invites (docs/adr/0011, 0012).
export const submitReview = onCall(callableOptions, countingRefusals(submitReviewHandler));
export const registerDevice = onCall(callableOptions, (request) => registerDeviceHandler(request));
export const unregisterDevice = onCall(callableOptions, (request) => unregisterDeviceHandler(request));
export const getInviteCode = onCall(callableOptions, (request) => getInviteCodeHandler(request));

// Phase 9: help and identity check (docs/adr/0014).
export const createSupportRequest = onCall(callableOptions, (request) => createSupportRequestHandler(request));
export const replySupport = onCall(callableOptions, (request) => replySupportHandler(request));
export const requestIdentityCheck = onCall(callableOptions, (request) => requestIdentityCheckHandler(request));

// Phase 9: the dashboard (docs/adr/0013). Every handler starts with
// requireAdmin. Exports must be written out: Firebase reads their names.
const adminCall = (name: keyof typeof ADMIN_HANDLERS, options = callableOptions): CallableFunction<unknown, Promise<unknown>> =>
  onCall(options, (request): Promise<unknown> => ADMIN_HANDLERS[name](request));
export const adminOverview = adminCall("adminOverview");
export const adminList = adminCall("adminList");
export const adminGet = adminCall("adminGet");
export const adminGetPhoto = adminCall("adminGetPhoto");
export const adminRevealContact = adminCall("adminRevealContact");
export const decideReport = adminCall("decideReport");
export const resolveDispute = adminCall("resolveDispute");
export const moderateReview = adminCall("moderateReview");
export const setSuspension = adminCall("setSuspension", idOptions);
export const clearProfileContent = adminCall("clearProfileContent");
export const adminCancelTrip = adminCall("adminCancelTrip");
export const adminCancelRequest = adminCall("adminCancelRequest");
export const decideIdentityCheck = adminCall("decideIdentityCheck");
export const answerSupport = adminCall("answerSupport");
export const closeSupport = adminCall("closeSupport");
export const updateBlockedWords = adminCall("updateBlockedWords");
export const updateSettings = adminCall("updateSettings");
export const removeRejoinBlock = adminCall("removeRejoinBlock", idOptions);
export const lookedAtSignal = adminCall("lookedAtSignal");

/** A suspension closes trips and requests, and the badge is checked again. */
export const onAccountStatusWritten = onDocumentWritten(
  { document: "account_status/{uid}", retry: true },
  async (event) => {
    const after = event.data?.after?.data();
    if (after?.suspended === true && after.cleanupDone === false) await cleanUpSuspended(event.params.uid);
    if (after && after.suspended !== event.data?.before?.data()?.suspended) await evaluateTrust(event.params.uid);
  },
);

/** Photo evidence: copied after the report or problem was written. */
export const onReportWritten = onDocumentWritten({ document: "reports/{id}", retry: true }, async (event) => {
  if (event.data?.after?.get("status") === "open") await copyReportEvidence(event.params.id);
});
export const onDisputeEvidence = onDocumentWritten(
  { document: "disputes/{id}/private/{part}", retry: true },
  async (event) => {
    if (event.data?.after?.exists && event.params.part.startsWith("evidence")) await copyDisputeEvidence(event.params.id);
  },
);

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

/** Once a day (Phase 10): blocks of suspended people that ended, and who an admin should look at. */
export const dailyCleanup = onSchedule({ ...jobOptions, schedule: "every day 04:00" }, () =>
  runJobs([() => runRejoinCleanup(), () => runSafetySignals()]),
);

/** Once a day (Phase 10, D1): data that was kept long enough. Alone, because it may need all its time. */
export const dailyRetention = onSchedule({ ...jobOptions, schedule: "every day 04:30" }, async () => {
  await runRetention();
});

/**
 * Scheduled trip job. On a real project this uses Cloud Scheduler (needs
 * the Blaze plan). The emulator does not run schedules by itself: use
 * `npm --prefix functions run tick` while the emulators run.
 */
export const tripLifecycle = onSchedule(
  { ...jobOptions, schedule: "every 15 minutes" },
  () => runJobs([() => runTripLifecycle(), () => runRequestLifecycle(), () => runOrderLifecycle(), () => runSuspensionCleanup()]),
);

/** Phase 8: apart from tripLifecycle, so a long run there delays no reminder. */
export const notificationLifecycle = onSchedule({ ...jobOptions, schedule: "every 15 minutes" }, () =>
  runJobs([() => runReminders(), () => runReviewPublishing(), () => runNotificationCleanup(), () => runEvidenceCleanup()]),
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
 * Keeps the person summaries on trips and requests fresh.
 */
export const onUserProfileWritten = onDocumentWritten("users/{uid}", async (event) => {
  const before = event.data?.before?.data();
  const after = event.data?.after?.data();
  await syncTravelerTrips(event.params.uid, before, after);
  await syncUserRequests(event.params.uid, before, after);
  await syncReviewSummaries(event.params.uid, before, after);
  await trustOnProfileChange(event.params.uid, before, after);
});
