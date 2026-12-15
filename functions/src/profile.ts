import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import type { UserRecord } from "firebase-admin/auth";

import { requireUid } from "./auth_guard";
import { DEFAULT_POLICY_VERSIONS, POLICY_TYPES, PolicyVersions } from "./config";
import { adminAuth, db } from "./firebase";
import { enforceRateLimit } from "./rate_limit";
import { parseCreateProfileInput } from "./validation";

/** Level 1: email AND phone verified (SPEC 6). Levels 2-3 come later. */
export function level1From(user: Pick<UserRecord, "emailVerified" | "phoneNumber">): 0 | 1 {
  return user.emailVerified && Boolean(user.phoneNumber) ? 1 : 0;
}

/** Current policy versions: app_settings/public, else the code defaults. */
export async function currentPolicyVersions(): Promise<PolicyVersions> {
  const snap = await db().collection("app_settings").doc("public").get();
  const stored = snap.get("policyVersions") as Partial<PolicyVersions> | undefined;
  const result = { ...DEFAULT_POLICY_VERSIONS };
  for (const type of POLICY_TYPES) {
    const v = stored?.[type];
    if (typeof v === "string" && v.length > 0) result[type] = v;
  }
  return result;
}

/**
 * createProfile: creates users/{uid} (public) and user_private/{uid}
 * (owner only) once. Policy versions must match the current ones from
 * app_settings, so the app cannot record a version the user never saw.
 */
export async function createProfileHandler(
  request: CallableRequest<unknown>,
): Promise<{ verificationLevel: number }> {
  const uid = requireUid(request);
  await enforceRateLimit(uid, "createProfile");
  const input = parseCreateProfileInput(request.data);

  const current = await currentPolicyVersions();
  for (const type of POLICY_TYPES) {
    if (input.acceptedPolicyVersions[type] !== current[type]) {
      throw new HttpsError("failed-precondition", "policy-outdated");
    }
  }

  const user = await adminAuth().getUser(uid);
  const level = level1From(user);
  const acceptedAt = Timestamp.now();
  const publicRef = db().collection("users").doc(uid);
  const privateRef = db().collection("user_private").doc(uid);

  await db().runTransaction(async (tx) => {
    const existing = await tx.get(publicRef);
    if (existing.exists) throw new HttpsError("already-exists", "profile-exists");
    tx.create(publicRef, {
      displayName: input.displayName,
      photoPath: null,
      city: input.city,
      bio: input.bio,
      verificationLevel: level,
      ratingAvg: 0,
      ratingCount: 0,
      completedOrders: 0,
      isSuspended: false,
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
  });
  return { verificationLevel: level };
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
