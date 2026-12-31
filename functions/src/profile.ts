import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import type { UserRecord } from "firebase-admin/auth";

import { isSuspendedStatus, readPerson, requireActive, statusRef } from "./account_status";
import { requireUid } from "./auth_guard";
import { IMAGE_LIMITS, POLICY_TYPES, PolicyVersions, currentPolicy } from "./config";
import { adminAuth, bucket, db } from "./firebase";
import { clearSlot, deletePhoto, preparePhoto, savePhoto } from "./images";
import { readInvite, writeReferral } from "./invites";
import { refuseWords } from "./moderation";
import { enforceRateLimit } from "./rate_limit";
import { refuseRejoin } from "./rejoin";
import { parseCreateProfileInput, parseUpdateProfileInput } from "./validation";

/** Level 1: email AND phone verified (SPEC 6). Levels 2-3 come later. */
export function level1From(user: Pick<UserRecord, "emailVerified" | "phoneNumber">): 0 | 1 {
  return user.emailVerified && Boolean(user.phoneNumber) ? 1 : 0;
}

/** Current policy versions: app_settings/public, else the code defaults. */
export async function currentPolicyVersions(): Promise<PolicyVersions> {
  const snap = await db().collection("app_settings").doc("public").get();
  return currentPolicy(snap.get("policyVersions"));
}

/**
 * createProfile: creates users/{uid} (public) and user_private/{uid}
 * (owner only) once. Policy versions must match the current ones from
 * app_settings, so the app cannot record a version the user never saw.
 */
export async function createProfileHandler(
  request: CallableRequest<unknown>,
): Promise<{ verificationLevel: number; inviteAccepted?: boolean }> {
  const uid = requireUid(request);
  await enforceRateLimit(uid, "createProfile");
  const input = parseCreateProfileInput(request.data);
  await refuseWords([input.displayName, input.bio]);

  const current = await currentPolicyVersions();
  for (const type of POLICY_TYPES) {
    if (input.acceptedPolicyVersions[type] !== current[type]) {
      throw new HttpsError("failed-precondition", "policy-outdated");
    }
  }

  const user = await adminAuth().getUser(uid);
  // The dashboard account stays apart from the app (plan section 4).
  if (user.customClaims?.admin === true) throw new HttpsError("permission-denied", "admin-account");
  await refuseRejoin(user);
  const level = level1From(user);
  const acceptedAt = Timestamp.now();
  const publicRef = db().collection("users").doc(uid);
  const privateRef = db().collection("user_private").doc(uid);

  const invited = await db().runTransaction(async (tx) => {
    const [existing, status] = await Promise.all([tx.get(publicRef), tx.get(statusRef(uid))]);
    if (existing.exists) throw new HttpsError("already-exists", "profile-exists");
    // A deletion that failed half way is no way back in for a suspended id.
    if (isSuspendedStatus(status)) throw new HttpsError("permission-denied", "account-suspended");
    const inviter = await readInvite(tx, uid, input.inviteCode);
    tx.create(publicRef, {
      displayName: input.displayName,
      photoPath: null,
      city: input.city,
      bio: input.bio,
      verificationLevel: level,
      ratingAvg: 0,
      ratingCount: 0,
      completedOrders: 0,
      customerRatingAvg: 0,
      customerRatingCount: 0,
      isTrustedTraveler: false,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.set(privateRef, {
      email: user.email ?? null,
      phone: user.phoneNumber ?? null,
      country: "QA",
      preferredLanguage: input.preferredLanguage,
      ageConfirmed18: true,
      // History is append-only: later acceptances are added, never edited.
      acceptedPolicies: POLICY_TYPES.map((type) => ({
        type,
        version: current[type],
        acceptedAt,
      })),
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    if (inviter) writeReferral(tx, uid, inviter);
    return inviter !== null;
  });
  // Only when a code was typed: the app says if it was used, never whose.
  const typed = (request.data as Record<string, unknown>).inviteCode;
  return typeof typed === "string" && typed.trim().length > 0
    ? { verificationLevel: level, inviteAccepted: invited }
    : { verificationLevel: level };
}

/**
 * refreshVerification: recomputes Level 1 from the Auth record and copies
 * the verified email/phone into user_private. Never lowers Level 2-3.
 */
export async function refreshVerificationHandler(
  request: CallableRequest<unknown>,
): Promise<{ verificationLevel: number }> {
  const uid = requireUid(request);
  await enforceRateLimit(uid, "refreshVerification");
  const user = await adminAuth().getUser(uid);
  await refuseRejoin(user);
  const publicRef = db().collection("users").doc(uid);
  const privateRef = db().collection("user_private").doc(uid);

  return db().runTransaction(async (tx) => {
    const snap = await tx.get(publicRef);
    if (!snap.exists) throw new HttpsError("failed-precondition", "no-profile");
    const stored = (snap.get("verificationLevel") as number | undefined) ?? 0;
    const level = stored >= 2 ? stored : level1From(user);
    tx.update(publicRef, { verificationLevel: level, updatedAt: FieldValue.serverTimestamp() });
    tx.update(privateRef, {
      email: user.email ?? null,
      phone: user.phoneNumber ?? null,
      updatedAt: FieldValue.serverTimestamp(),
    });
    return { verificationLevel: level };
  });
}

/**
 * updateProfile (Phase 10): name, area and bio. The app writes nothing on
 * `users` itself: here the blocked words and a daily limit apply, because
 * each change also rewrites the person's trips and requests.
 */
export async function updateProfileHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ updated: true }> {
  const uid = requireUid(request);
  const input = parseUpdateProfileInput(request.data);
  await enforceRateLimit(uid, "updateProfile", now);
  await refuseWords([input.displayName, input.bio]);
  await db().runTransaction(async (tx) => {
    const profile = requireActive(await readPerson(tx, uid));
    const same = profile.displayName === input.displayName && profile.city === input.city && (profile.bio ?? null) === input.bio;
    if (same) return;
    tx.update(db().collection("users").doc(uid), { ...input, updatedAt: FieldValue.serverTimestamp() });
  });
  return { updated: true };
}

/** removeProfilePhoto (Phase 10): the document first, then the file. */
export async function removeProfilePhotoHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ removed: true }> {
  const uid = requireUid(request);
  requireNoInput(request.data);
  await enforceRateLimit(uid, "removeProfilePhoto", now);
  await db().runTransaction(async (tx) => {
    const profile = requireActive(await readPerson(tx, uid));
    if ((profile.photoPath ?? null) === null) return;
    tx.update(db().collection("users").doc(uid), { photoPath: null, updatedAt: FieldValue.serverTimestamp() });
  });
  // The rules already refuse a photo that the profile does not name. An error
  // reaches the app, and a repeat deletes the file that was left.
  await bucket().file(avatarPath(uid)).delete({ ignoreNotFound: true });
  return { removed: true };
}

/** For callables without input: nothing or an empty object. */
function requireNoInput(data: unknown): void {
  if (data === undefined || data === null) return;
  if (typeof data !== "object" || Array.isArray(data) || Object.keys(data).length > 0) {
    throw new HttpsError("invalid-argument", "invalid-input");
  }
}

export const avatarPath = (uid: string): string => `users/${uid}/avatar.jpg`;

/**
 * setProfilePhoto (Phase 6, decision D4; closes BLM-R-0008): the app
 * uploads the picture to avatar_uploads/{uid}/pending.jpg; this checks it,
 * re-encodes it (no metadata, at most 512 px) and stores it as the profile
 * photo. The app can write neither the photo nor the profile itself
 * (firestore.rules, storage.rules).
 */
export async function setProfilePhotoHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ photoPath: string }> {
  const uid = requireUid(request);
  requireNoInput(request.data);
  await enforceRateLimit(uid, "setProfilePhoto", now);
  requireActive(await readPerson(null, uid));
  const photo = await preparePhoto(
    "avatar",
    uid,
    { maxBytes: IMAGE_LIMITS.avatarMaxBytes, maxAgeHours: 24, maxSide: IMAGE_LIMITS.avatarMaxSide },
    now,
  );
  const path = avatarPath(uid);
  await savePhoto(path, photo.jpeg);
  try {
    await db().runTransaction(async (tx) => {
      requireActive(await readPerson(tx, uid));
      tx.update(db().collection("users").doc(uid), { photoPath: path, updatedAt: FieldValue.serverTimestamp() });
    });
  } catch (error) {
    // The account was deleted meanwhile: leave no readable photo behind.
    if (!(await db().collection("users").doc(uid).get()).exists) await deletePhoto(path);
    throw error;
  }
  await clearSlot(photo);
  return { photoPath: path };
}
