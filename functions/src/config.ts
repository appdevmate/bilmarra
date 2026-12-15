/**
 * Backend configuration for Bilmarra Cloud Functions.
 *
 * REGION is a proposal (docs/board risk BLM-R-0004): me-central1 (Doha).
 * The owner must confirm it before the first real deploy. In the emulator
 * the region has no effect on cost or data location.
 */
export const REGION = "me-central1";

/** True when running in the Firebase Local Emulator Suite. */
export const isEmulator = (): boolean => process.env.FUNCTIONS_EMULATOR === "true";

/**
 * Qatar municipalities (launch market). Keep in sync with firestore.rules
 * (isArea) and lib/features/profile/domain/qatar_areas.dart.
 */
export const QATAR_AREAS: readonly string[] = [
  "doha",
  "al_rayyan",
  "al_wakrah",
  "al_khor",
  "al_shamal",
  "umm_salal",
  "al_daayen",
  "al_shahaniya",
];

export const POLICY_TYPES = ["terms", "privacy", "guidelines"] as const;
export type PolicyType = (typeof POLICY_TYPES)[number];
export type PolicyVersions = Record<PolicyType, string>;

/**
 * Fallback policy versions, used only when app_settings/public has none
 * (for example a fresh emulator without the seed). The seed script writes
 * the same values. The policy texts are DRAFTS that need legal review.
 */
export const DEFAULT_POLICY_VERSIONS: PolicyVersions = {
  terms: "2026-12-15-draft",
  privacy: "2026-12-15-draft",
  guidelines: "2026-12-15-draft",
};

/** Per-user call limits: max calls in a rolling window (seconds). */
export const RATE_LIMITS = {
  createProfile: { max: 5, windowSeconds: 3600 },
  refreshVerification: { max: 10, windowSeconds: 3600 },
  deleteMyAccount: { max: 3, windowSeconds: 3600 },
} as const;
export type RateLimitedAction = keyof typeof RATE_LIMITS;

/** Account deletion needs a sign-in within this many seconds. */
export const RECENT_SIGN_IN_SECONDS = 5 * 60;

export const LIMITS = {
  displayNameMin: 2,
  displayNameMax: 50,
  bioMax: 300,
} as const;
