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

/** A soft check: phone numbers and emails. */
export function hasContactInfo(text: string): boolean {
  return (
    CONTACT_DIGITS.test(text.replace(DIGIT_SEPARATORS, "")) ||
    CONTACT_EMAIL.test(text)
  );
}

const LINK = /(https?:\/\/|www\.|\bwa\.me\b|\bt\.me\b|\b[a-z0-9-]+\.(com|net|org|qa|me|io|ly|app|co|info|biz)\b)/i;
const HANDLE = /(^|[^\w@])@[A-Za-z0-9_.]{3,}/;
/** Whole words in Latin letters: "instant" and "install" are fine. */
const APP_NAMES =
  /(\b(whats\s*app|wh?ats?ap|telegram|insta(gram)?|snap(chat)?|tik\s*tok)\b|واتس|واتساب|تلغرام|تليجرام|انستا|إنستا|سناب|تيك\s*توك)/i;

/**
 * The check for every text other people see: phone numbers and emails as in
 * hasContactInfo, plus links, @handles and messaging app names. Clients
 * write none of these texts, so the rules need no copy.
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

export interface PublicProfileInput {
  displayName: string;
  city: string;
  bio: string | null;
}

/** Name, area and bio: the one check for createProfile and updateProfile. */
function parsePublicProfile(data: Record<string, unknown>): PublicProfileInput {
  if (typeof data.displayName !== "string") throw invalid("displayName");
  const displayName = data.displayName.trim().replace(/\s+/g, " ");
  if (displayName.length < LIMITS.displayNameMin || displayName.length > LIMITS.displayNameMax) throw invalid("displayName");
  // Its own answer, as everywhere else: it is counted (signals.ts).
  if (hasContactOrLink(displayName)) throw new HttpsError("invalid-argument", "contact-info");
  if (typeof data.city !== "string" || !QATAR_AREAS.includes(data.city)) throw invalid("city");
  let bio: string | null = null;
  if (data.bio !== undefined && data.bio !== null) {
    if (typeof data.bio !== "string") throw invalid("bio");
    const trimmed = data.bio.trim();
    if (trimmed.length > LIMITS.bioMax) throw invalid("bio");
    if (hasContactOrLink(trimmed)) throw new HttpsError("invalid-argument", "contact-info");
    bio = trimmed.length === 0 ? null : trimmed;
  }
  return { displayName, city: data.city, bio };
}

/** updateProfile (Phase 10): all three fields, nothing else. */
export function parseUpdateProfileInput(data: unknown): PublicProfileInput {
  if (!isRecord(data)) throw invalid("input");
  for (const key of Object.keys(data)) {
    if (!["displayName", "city", "bio"].includes(key)) throw invalid(key);
  }
  return parsePublicProfile(data);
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

  const { displayName, city, bio } = parsePublicProfile(data);

  const preferredLanguage = data.preferredLanguage;
  if (preferredLanguage !== "ar" && preferredLanguage !== "en") {
    throw invalid("preferredLanguage");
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
