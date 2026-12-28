import { HttpsError } from "firebase-functions/https";

import { cleanInviteCode } from "./invite_code";
import { LIMITS, POLICY_TYPES, PolicyVersions, QATAR_AREAS } from "./config";

export interface CreateProfileInput {
  displayName: string;
  city: string;
  preferredLanguage: "ar" | "en";
  bio: string | null;
  ageConfirmed18: true;
  acceptedPolicyVersions: PolicyVersions;
  /** Phase 8: a friend's code. A wrong one is null, never an error. */
  inviteCode: string | null;
}

const CONTACT_DIGITS = /[0-9٠-٩۰-۹]{8,}/;
const DIGIT_SEPARATORS = /[\s.-]/g;
const CONTACT_EMAIL = /[^\s@]+@[^\s@]+\.[^\s@]+/;

/** Arabic-Indic and Persian digits as 0-9. */
export const toWesternDigits = (text: string): string =>
  text
    .replace(/[٠-٩]/g, (d) => String(d.charCodeAt(0) - 0x0660))
    .replace(/[۰-۹]/g, (d) => String(d.charCodeAt(0) - 0x06f0));

/** Same soft check as firestore.rules hasContactInfo(). */
export function hasContactInfo(text: string): boolean {
  return (
    CONTACT_DIGITS.test(text.replace(DIGIT_SEPARATORS, "")) ||
    CONTACT_EMAIL.test(text)
  );
}

const LINK = /(https?:\/\/|www\.|\bwa\.me\b|\bt\.me\b|\b[a-z0-9-]+\.(com|net|org|qa|me|io|ly|app|co|info|biz)\b)/i;
const HANDLE = /(^|[^\w@])@[A-Za-z0-9_.]{3,}/;
const APP_NAMES =
  /(whats\s*app|wh?ats?ap|telegram|insta(gram)?|snap(chat)?|tik\s*tok|واتس|واتساب|تلغرام|تليجرام|انستا|إنستا|سناب|تيك\s*توك)/i;

/**
 * Stronger check for trip text (Phase 4): phone numbers and emails as in
 * hasContactInfo, plus links, @handles and messaging app names. Server only:
 * trip text is never written by clients, so the rules need no copy.
 */
export function hasContactOrLink(text: string): boolean {
  return hasContactInfo(text) || LINK.test(text) || HANDLE.test(text) || APP_NAMES.test(text);
}

function invalid(field: string): HttpsError {
  return new HttpsError("invalid-argument", `invalid-${field}`);
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/** Validates and normalises createProfile input. Throws invalid-argument. */
export function parseCreateProfileInput(data: unknown): CreateProfileInput {
  if (!isRecord(data)) throw invalid("input");
  const allowed = new Set([
    "displayName",
    "city",
    "preferredLanguage",
    "bio",
    "ageConfirmed18",
    "acceptedPolicyVersions",
    "inviteCode",
  ]);
  for (const key of Object.keys(data)) {
    if (!allowed.has(key)) throw invalid(key);
  }

  const rawName = data.displayName;
  if (typeof rawName !== "string") throw invalid("displayName");
  const displayName = rawName.trim().replace(/\s+/g, " ");
  if (
    displayName.length < LIMITS.displayNameMin ||
    displayName.length > LIMITS.displayNameMax ||
    hasContactInfo(displayName)
  ) {
    throw invalid("displayName");
  }

  const city = data.city;
  if (typeof city !== "string" || !QATAR_AREAS.includes(city)) throw invalid("city");

  const preferredLanguage = data.preferredLanguage;
  if (preferredLanguage !== "ar" && preferredLanguage !== "en") {
    throw invalid("preferredLanguage");
  }

  let bio: string | null = null;
  if (data.bio !== undefined && data.bio !== null) {
    if (typeof data.bio !== "string") throw invalid("bio");
    const trimmed = data.bio.trim();
    if (trimmed.length > LIMITS.bioMax || hasContactInfo(trimmed)) throw invalid("bio");
    bio = trimmed.length === 0 ? null : trimmed;
  }

  if (data.ageConfirmed18 !== true) throw invalid("ageConfirmed18");

  const versions = data.acceptedPolicyVersions;
  if (!isRecord(versions)) throw invalid("acceptedPolicyVersions");
  const accepted = {} as PolicyVersions;
  for (const type of POLICY_TYPES) {
    const v = versions[type];
    if (typeof v !== "string" || v.length === 0 || v.length > 40) {
      throw invalid("acceptedPolicyVersions");
    }
    accepted[type] = v;
  }

  return {
    displayName,
    city,
    preferredLanguage,
    bio,
    ageConfirmed18: true,
    acceptedPolicyVersions: accepted,
    inviteCode: cleanInviteCode(data.inviteCode),
  };
}
