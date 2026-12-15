/**
 * Bilmarra callable Cloud Functions (2nd gen).
 * Emulator only until the owner approves a real Firebase project and Blaze.
 *
 * App Check is enforced in real projects. The Functions emulator does not
 * verify App Check tokens, so enforcement is off there.
 */
import { CallableOptions, onCall } from "firebase-functions/https";
import { setGlobalOptions } from "firebase-functions/options";

import { deleteMyAccountHandler } from "./account";
import { REGION, isEmulator } from "./config";
import { reportContentHandler, setFavoriteHandler } from "./discovery";
import { createProfileHandler, refreshVerificationHandler } from "./profile";

setGlobalOptions({ region: REGION, maxInstances: 10 });

const callableOptions: CallableOptions = {
  enforceAppCheck: !isEmulator(),
};

export const createProfile = onCall(callableOptions, createProfileHandler);
export const refreshVerification = onCall(callableOptions, refreshVerificationHandler);
export const deleteMyAccount = onCall(callableOptions, (request) => deleteMyAccountHandler(request));
export const setFavorite = onCall(callableOptions, setFavoriteHandler);
export const reportContent = onCall(callableOptions, reportContentHandler);
