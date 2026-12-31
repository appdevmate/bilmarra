import { FieldValue } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";

import { isSuspendedStatus, statusRef } from "./account_status";
import { clearAdminNotes } from "./admin_actions";
import { requireUid } from "./auth_guard";
import { RECENT_SIGN_IN_SECONDS } from "./config";
import { preserveEvidence } from "./evidence";
import { adminAuth, bucket, db } from "./firebase";
import { enforceRateLimit } from "./rate_limit";
import { deleteChatData } from "./chat";
import { deleteIdentityData } from "./identity";
import { UPLOAD_PREFIXES } from "./images";
import { deleteInviteData } from "./invites";
import { deleteOrderData } from "./orders";
import { deleteDevices, deleteNotifications } from "./push";
import { blockIdentifiers, startRejoinBlock } from "./rejoin";
import { deleteRequestData, deleteRequestPhotos } from "./requests";
import { deleteReviewData } from "./reviews";
import { deleteSignals } from "./signals";
import { deleteSupportData } from "./support";
import { deleteTravelerData } from "./trips";
import { deleteTrustData } from "./trust";

function isCode(error: unknown, code: string): boolean {
  return typeof error === "object" && error !== null && (error as { code?: unknown }).code === code;
}

/**
 * deleteMyAccount: removes everything Phases 2-4 store about the caller
 * (profile, private data, saved locations, favorites, photo, trips; the
 * user's name, text and photos on requests) and
 * other users' favorites that point to the caller. Reports the
 * user filed stay for moderation (they hold only the reporter's uid).
 * Data goes first and the Auth user last, so a failed run can be retried.
 * Later phases add their collections here (see docs/adr/0005, "Account
 * deletion"). The audit entry holds no personal data.
 */
export async function deleteMyAccountHandler(
  request: CallableRequest<unknown>,
  nowSeconds: number = Math.floor(Date.now() / 1000),
): Promise<{ deleted: true }> {
  const uid = requireUid(request);
  const authTime = Number(request.auth?.token.auth_time ?? 0);
  if (!(nowSeconds - authTime <= RECENT_SIGN_IN_SECONDS)) {
    throw new HttpsError("failed-precondition", "recent-sign-in-required");
  }
  await enforceRateLimit(uid, "deleteMyAccount");

  // Sign the user out on every device first, so no session keeps writing
  // while the data is removed. A retry after a partial run finds no user.
  try {
    await adminAuth().revokeRefreshTokens(uid);
  } catch (error) {
    if (!isCode(error, "auth/user-not-found")) throw error;
  }

  // Phase 10 (D3): a suspended person's phone and email stay blocked. First,
  // before anything that could stop this run half way.
  const suspended = isSuspendedStatus(await statusRef(uid).get());
  if (suspended) await blockIdentifiers(uid);

  // Phase 8: phones first, so nothing is pushed during the deletion.
  await deleteDevices(uid);

  const firestore = db();
  const [locations, favorites] = await Promise.all([
    firestore.collection("saved_locations").where("uid", "==", uid).get(),
    firestore.collection("favorites").where("uid", "==", uid).get(),
  ]);
  // At most 10 saved locations + 100 favorites + 3 docs: one batch (limit 500).
  const batch = firestore.batch();
  locations.docs.forEach((doc) => batch.delete(doc.ref));
  favorites.docs.forEach((doc) => batch.delete(doc.ref));
  batch.delete(firestore.collection("favorite_counts").doc(uid));
  batch.delete(firestore.collection("users").doc(uid));
  batch.delete(firestore.collection("user_private").doc(uid));
  await batch.commit();

  // Phase 4: the user's trips (and guest copies), then other users'
  // favorites of this user, in pages. After the profile is gone, so a
  // publishTrip running at the same time fails its profile check.
  // Phase 5: requests first (cancel, give places back, scrub the user's
  // name, text and photo), then the trips themselves.
  // Phase 7: running orders follow the "System events" table there, and
  // chat text is copied as evidence before deleteChatData removes it.
  await deleteRequestData(uid);
  await deleteOrderData(uid);
  await deleteTravelerData(uid);
  // Phase 9: photos that a report or problem needs. A failed copy stops the
  // deletion here, before the chat photos and the sign-in go: the person can
  // run it again.
  await preserveEvidence(uid);
  await deleteRequestPhotos(uid);
  // Phase 6: the user's messages, photos, shared number, blocks, chat state.
  await deleteChatData(uid);
  // Phase 8. The list goes last: closing requests above adds entries.
  await deleteReviewData(uid);
  await deleteTrustData(uid);
  await deleteInviteData(uid);
  await firestore.collection("alert_counts").doc(uid).delete();
  // Phase 9: help requests, identity check, the notes of admins about the person.
  await deleteSupportData(uid);
  await deleteIdentityData(uid);
  await clearAdminNotes(uid);
  // Phase 10. After everything that could still count something.
  await deleteSignals(uid);
  await deleteNotifications(uid);

  await bucket().deleteFiles({ prefix: `users/${uid}/` });
  for (const prefix of UPLOAD_PREFIXES) {
    await bucket()
      .deleteFiles({ prefix: `${prefix}${uid}/` })
      .catch(() => undefined);
  }

  await firestore.collection("account_deletions").add({
    deletedAt: FieldValue.serverTimestamp(),
    method: "self-service",
  });
  await firestore.collection("rate_limits").doc(uid).delete();

  try {
    await adminAuth().deleteUser(uid);
  } catch (error) {
    if (!isCode(error, "auth/user-not-found")) throw error;
  }
  if (suspended) await startRejoinBlock(uid);
  // Last: until the sign-in is gone, createProfile must still see a suspension.
  await statusRef(uid).delete();
  logger.info("account deleted", { method: "self-service" });
  return { deleted: true };
}
