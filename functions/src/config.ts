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

/** Arabic and English text. */
export interface Localized {
  ar: string;
  en: string;
}

/** Municipality names. Keep ids in sync with QATAR_AREAS. */
export const AREA_NAMES: Record<string, Localized> = {
  doha: { ar: "الدوحة", en: "Doha" },
  al_rayyan: { ar: "الريان", en: "Al Rayyan" },
  al_wakrah: { ar: "الوكرة", en: "Al Wakrah" },
  al_khor: { ar: "الخور", en: "Al Khor" },
  al_shamal: { ar: "الشمال", en: "Al Shamal" },
  umm_salal: { ar: "أم صلال", en: "Umm Salal" },
  al_daayen: { ar: "الضعاين", en: "Al Daayen" },
  al_shahaniya: { ar: "الشحانية", en: "Al Shahaniya" },
};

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
  privacy: "2026-12-31-draft",
  guidelines: "2026-12-15-draft",
};

/** The stored versions, with the defaults for missing ones. */
export function currentPolicy(stored: unknown): PolicyVersions {
  const s = (typeof stored === "object" && stored !== null ? stored : {}) as Record<string, unknown>;
  const result = { ...DEFAULT_POLICY_VERSIONS };
  for (const type of POLICY_TYPES) {
    const v = s[type];
    if (typeof v === "string" && v.length > 0) result[type] = v;
  }
  return result;
}

/** Per-user call limits: max calls in a rolling window (seconds). */
export const RATE_LIMITS = {
  createProfile: { max: 5, windowSeconds: 3600 },
  // Phase 10: the app no longer writes the profile itself.
  updateProfile: { max: 20, windowSeconds: 86400 },
  removeProfilePhoto: { max: 20, windowSeconds: 86400 },
  refreshVerification: { max: 10, windowSeconds: 3600 },
  deleteMyAccount: { max: 3, windowSeconds: 3600 },
  setFavorite: { max: 60, windowSeconds: 3600 },
  reportContent: { max: 10, windowSeconds: 3600 },
  // Phase 4 (owner decision D1, 16 Dec 2026): at most 10 new trips a day.
  publishTrip: { max: 10, windowSeconds: 86400 },
  updateTrip: { max: 30, windowSeconds: 86400 },
  cancelTrip: { max: 20, windowSeconds: 86400 },
  completeTrip: { max: 20, windowSeconds: 86400 },
  // Phase 5 (plan v2, owner approved 20 Dec 2026): requests and offers.
  createRequest: { max: 20, windowSeconds: 86400 },
  makeOffer: { max: 60, windowSeconds: 86400 },
  acceptOffer: { max: 40, windowSeconds: 86400 },
  declineRequest: { max: 40, windowSeconds: 86400 },
  cancelRequest: { max: 40, windowSeconds: 86400 },
  markRequestSeen: { max: 200, windowSeconds: 86400 },
  // Phase 6 (plan v2.1, owner approved 21 Dec 2026, D2): chat. One key per
  // window, because a key has one window.
  sendMessage_min: { max: 20, windowSeconds: 60 },
  sendMessage_day: { max: 200, windowSeconds: 86400 },
  sendPhoto_day: { max: 30, windowSeconds: 86400 },
  markConversationRead: { max: 1000, windowSeconds: 86400 },
  sharePhone: { max: 20, windowSeconds: 86400 },
  stopSharingPhone: { max: 20, windowSeconds: 86400 },
  blockUser: { max: 10, windowSeconds: 86400 },
  unblockUser: { max: 20, windowSeconds: 86400 },
  // Phase 7 (plan v2.1, owner approved 22 Dec 2026): orders.
  advanceOrder: { max: 100, windowSeconds: 86400 },
  cancelOrder: { max: 10, windowSeconds: 86400 },
  setMeetingPoint: { max: 30, windowSeconds: 86400 },
  agreeMeetingPoint: { max: 30, windowSeconds: 86400 },
  createDeliveryCode: { max: 20, windowSeconds: 86400 },
  submitDeliveryCode: { max: 40, windowSeconds: 86400 },
  confirmReceipt: { max: 20, windowSeconds: 86400 },
  openDispute: { max: 5, windowSeconds: 86400 },
  withdrawDispute: { max: 5, windowSeconds: 86400 },
  addDisputeStatement: { max: 10, windowSeconds: 86400 },
  resolveDispute: { max: 200, windowSeconds: 86400 },
  // Phase 6 (D4): profile photos go through the server (re-encoded).
  setProfilePhoto: { max: 20, windowSeconds: 86400 },
  // Phase 8 (plan v2, owner approved 28 Dec 2026): reviews, notifications.
  submitReview: { max: 20, windowSeconds: 86400 },
  moderateReview: { max: 200, windowSeconds: 86400 },
  registerDevice: { max: 60, windowSeconds: 86400 },
  getInviteCode: { max: 20, windowSeconds: 86400 },
  // Phase 9 (plan v2, owner approved 29 Dec 2026): help, identity, dashboard.
  createSupportRequest: { max: 5, windowSeconds: 86400 },
  replySupport: { max: 30, windowSeconds: 86400 },
  requestIdentityCheck: { max: 3, windowSeconds: 86400 },
  adminRead: { max: 3000, windowSeconds: 86400 },
  adminWrite: { max: 500, windowSeconds: 86400 },
  adminPhoto: { max: 500, windowSeconds: 86400 },
  adminRevealContact: { max: 30, windowSeconds: 86400 },
} as const;
export type RateLimitedAction = keyof typeof RATE_LIMITS;

/** Account deletion needs a sign-in within this many seconds. */
export const RECENT_SIGN_IN_SECONDS = 5 * 60;

export const LIMITS = {
  displayNameMin: 2,
  displayNameMax: 50,
  bioMax: 300,
} as const;

/** Favorites (SPEC 22-A, 22-B): most saved travelers + destinations per user. */
export const FAVORITES_MAX = 100;
export const FAVORITE_TYPES = ["traveler", "destination"] as const;
export type FavoriteType = (typeof FAVORITE_TYPES)[number];

/** Trip reports (Phase 3). Reviewed by moderators in Phase 9. */
export const REPORT_REASONS = [
  "prohibited_item",
  "scam",
  "contact_info",
  "offensive",
  "other",
] as const;
export type ReportReason = (typeof REPORT_REASONS)[number];
export const REPORT_NOTE_MAX = 300;

/** Trip statuses that anyone may see (SPEC 8). */
export const VISIBLE_TRIP_STATUSES = ["published", "active"] as const;

/** Trips that are still open (they can be edited, cancelled, requested). */
export const OPEN_TRIP_STATUSES = VISIBLE_TRIP_STATUSES;

/** Every trip status (SPEC 8). `draft` stays on the device (decision D4). */
export const TRIP_STATUSES = [
  "draft",
  "published",
  "active",
  "completed",
  "cancelled",
  "expired",
] as const;
export type TripStatus = (typeof TRIP_STATUSES)[number];

/** Trip categories. Keep in sync with lib/features/trips/domain/trip_enums.dart. */
export const TRIP_CATEGORIES = [
  "malls",
  "coffee",
  "restaurants",
  "supermarkets",
  "electronics",
  "pharmacies",
  "cinema",
  "travel",
  "other",
] as const;
export type TripCategory = (typeof TRIP_CATEGORIES)[number];

export const DELIVERY_METHODS = ["meetPublic", "deliverToCustomer", "arrangePickup"] as const;
export type DeliveryMethod = (typeof DELIVERY_METHODS)[number];

/**
 * Trip form limits. Owner decision D1 (16 Dec 2026), a business rule.
 * Keep in sync with TripLimits in lib/features/trips/domain/trip_validator.dart.
 */
export const TRIP_LIMITS = {
  minRequests: 1,
  maxRequests: 10,
  minWeightKg: 1,
  maxWeightKg: 50,
  minFeeQar: 0,
  maxFeeQar: 1000,
  maxNotesLength: 300,
  maxOpenTrips: 5,
  maxDaysAhead: 30,
  maxTripDays: 7,
} as const;

/** International trips: off until legal review (SPEC 20). */
export const INTERNATIONAL_TRIPS_ENABLED = false;

/**
 * Request form and negotiation limits. Owner decision D1 (Phase 5, 20 Dec
 * 2026), a business rule. Keep in sync with RequestLimits in
 * lib/features/requests/domain/request_form.dart (RequestLimits).
 */
export const REQUEST_LIMITS = {
  itemNameMin: 2,
  itemNameMax: 60,
  descriptionMax: 300,
  brandMax: 40,
  instructionsMax: 300,
  quantityMin: 1,
  quantityMax: 20,
  priceMinQar: 1,
  /** Higher values are "high-value goods", a restricted category (SPEC 21). */
  priceMaxQar: 1000,
  feeMinQar: 0,
  feeMaxQar: 1000,
  offerNoteMax: 150,
  maxOffersPerRequest: 10,
  offerLifetimeHours: 24,
  maxOpenPerCustomer: 10,
  maxOpenPerCustomerPerTrip: 1,
  maxWaitingPerTrip: 20,
  urlMax: 500,
  photoMaxBytes: 5 * 1024 * 1024,
  /** Upload slots older than this are cleared by the scheduled job. */
  uploadSlotMaxAgeHours: 24,
} as const;

/** Request statuses (SPEC 13 steps 1-4 plus Rejected, Cancelled, Expired). */
export const REQUEST_STATUSES = [
  "submitted",
  "reviewing",
  "negotiating",
  "quote_accepted",
  "rejected",
  "cancelled",
  "expired",
] as const;
export type RequestStatus = (typeof REQUEST_STATUSES)[number];

/** Still being negotiated: an offer can be made, accepted or declined. */
export const OPEN_REQUEST_STATUSES = ["submitted", "reviewing", "negotiating"] as const;

/** Open or agreed: closed by suspension, trip cancellation, deletion. */
export const LIVE_REQUEST_STATUSES = [...OPEN_REQUEST_STATUSES, "quote_accepted"] as const;

/** Why a traveler declines (optional). */
export const DECLINE_REASONS = [
  "not_available",
  "item_not_found",
  "too_far",
  "fee_too_low",
  "other",
] as const;
export type DeclineReason = (typeof DECLINE_REASONS)[number];

/**
 * Product link hosts that are refused (social, messaging, link pages, short
 * links): they are used to pass contact details. A block list can be
 * bypassed; the app shows only the host and can copy the link; it never opens it (ADR 0008).
 */
export const BLOCKED_LINK_HOSTS = [
  "wa.me",
  "whatsapp.com",
  "t.me",
  "telegram.me",
  "telegram.org",
  "instagram.com",
  "instagr.am",
  "snapchat.com",
  "tiktok.com",
  "facebook.com",
  "fb.com",
  "fb.me",
  "m.me",
  "messenger.com",
  "x.com",
  "twitter.com",
  "linkedin.com",
  "linktr.ee",
  "linkin.bio",
  "beacons.ai",
  "bit.ly",
  "tinyurl.com",
  "t.co",
  "goo.gl",
  "ow.ly",
  "is.gd",
  "buff.ly",
  "rebrand.ly",
  "cutt.ly",
  "shorturl.at",
  "rb.gy",
  "tiny.cc",
  "discord.gg",
  "discord.com",
  "signal.me",
  "signal.group",
  "viber.com",
  "imo.im",
  "botim.me",
] as const;

/**
 * Chat limits. Owner decision D2 (Phase 6, 21 Dec 2026), a business rule.
 * Keep in sync with ChatLimits in lib/features/chat/domain/chat_limits.dart.
 */
export const CHAT_LIMITS = {
  textMax: 1000,
  captionMax: 300,
  photoMaxBytes: 5 * 1024 * 1024,
  /** Upload slots older than this are cleared by the scheduled job. */
  uploadSlotMaxAgeHours: 24,
  /** Messages copied into a conversation report as evidence. */
  reportEvidenceMax: 30,
  /** Characters of the last message kept on the conversation for the list. */
  previewMax: 80,
} as const;

/** Message kinds. `phone` holds no number: see conversations/{id}/shared_phones. */
export const MESSAGE_KINDS = ["text", "photo", "receipt", "phone"] as const;
export type MessageKind = (typeof MESSAGE_KINDS)[number];

/** clientMessageId: a UUID v4 made by the app (one send per id). */
export const CLIENT_MESSAGE_ID = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;

/**
 * Order limits (Phase 7, BLM-D-0017). Times are in order_moves.ts. Keep in
 * sync with OrderRules in lib/features/orders/domain/order.dart.
 */
export const ORDER_LIMITS = {
  codeTries: 5,
  codesPerOrder: 10,
  wrongTriesPerOrder: 20,
  disputesPerPerson: 2,
  disputeNoteMax: 500,
  addressMin: 5,
  addressMax: 200,
  meetingNoteMax: 120,
  meetAtMaxDays: 40,
} as const;

/** Why a person cancels an order (before the item is bought). */
export const ORDER_CANCEL_REASONS = ["changed_plans", "item_not_found", "price_changed", "no_reply", "other"] as const;

/** Why a person reports a problem with an order. */
export const DISPUTE_REASONS = [
  "not_received",
  "wrong_item",
  "damaged",
  "no_show",
  "payment",
  "other",
] as const;

/** Images: decoded and re-encoded on the server (D4, BLM-R-0008, R-0020). */
export const IMAGE_LIMITS = {
  /** Largest picture the decoder accepts (pixels), against decompression bombs. */
  maxInputPixels: 24_000_000,
  /** Longest side after re-encoding. */
  maxSide: 2048,
  avatarMaxSide: 512,
  jpegQuality: 82,
  avatarMaxBytes: 2 * 1024 * 1024,
} as const;

// ------------------------------------------------------------- Phase 8
// Owner decisions D1-D5 (28 Dec 2026, BLM-D-0018), business rules.

/** Reviews (D1). Keep in sync with ReviewRules in lib/features/reviews. */
export const REVIEW_LIMITS = { openDays: 7, textMax: 500 } as const;
export const REVIEW_SCORES = ["communication", "reliability", "timeliness", "overall"] as const;
export type ReviewScore = (typeof REVIEW_SCORES)[number];

/** Trusted traveler (D2). */
export const TRUST_RULES = {
  accountDays: 30,
  customers: 5,
  raters: 3,
  average: 4.5,
  loseBelow: 4,
} as const;

/** Reminders (D3). */
export const REMINDERS = { beforeHours: 2, minWindowHours: 4, tripBeforeHours: 1 } as const;

export const PUSH_LIMITS = {
  maxPhones: 10,
  /** A push for something older is not sent. */
  maxAgeMinutes: 60,
  listDays: 30,
  phoneDays: 60,
  claimDays: 2,
} as const;

/** Trip alerts: one a day per place, five a day per person. */
export const ALERT_LIMITS = { perDay: 5, peoplePerTrip: 500 } as const;

// ------------------------------------------------------------- Phase 9
// Owner decisions D1-D5 (29 Dec 2026, BLM-D-0019).

export const ADMIN_LIMITS = { sessionHours: 12, noteMin: 5, noteMax: 500, page: 25 } as const;

/** Shown to the suspended person as a group; the note never is. */
export const SUSPEND_REASONS = ["prohibited_items", "scam", "offensive", "fake_account", "other"] as const;
export const REPORT_DECISIONS = ["resolved", "dismissed"] as const;
/** "mistake": a hidden review is shown again. */
export const REVIEW_MODERATION_REASONS = ["offensive", "contact_info", "false_review", "mistake", "other"] as const;
export const REMOVAL_REASONS = ["prohibited_item", "scam", "contact_info", "offensive", "other"] as const;

/** Help requests (SPEC 22-K). Keep in sync with SupportRules in the app. */
export const SUPPORT_TOPICS = ["account", "order", "trip", "safety", "suspension", "other"] as const;
export const SUPPORT_LIMITS = { textMin: 10, textMax: 1000, maxOpen: 3, maxMessages: 20 } as const;

export const IDENTITY_REJECT_REASONS = ["unclear", "no_match", "other"] as const;

/** Blocked words (D5): most words in one list, and their length. */
export const WORD_LIMITS = { maxWords: 500, min: 2, max: 40 } as const;

// ------------------------------------------------------------ Phase 10
// Owner decisions D1-D4 (31 Dec 2026, BLM-D-0021).

/** D3: how long the phone and email of a suspended, deleted account stay blocked. */
export const REJOIN_BLOCK_DAYS = 365;

/** D1: how long data is kept after its end (docs/data-retention.md). */
export const RETENTION = {
  /** Messages, photos and private texts of an ended request. */
  detailsMonths: 6,
  /** Trips, requests, orders, logs, invites. */
  historyMonths: 24,
  /** Decided reports and problems, closed questions, old suspensions. */
  decidedMonths: 12,
  /** What an admin wrote in a note. */
  noteMonths: 12,
  /** Counters that nobody used. */
  counterDays: 30,
} as const;

/** D2: when a person comes on the "To check" page. */
export const SIGNAL_RULES = {
  days: 30,
  /** For refused texts and wrong codes. */
  countDays: 7,
  maxCountPerDay: 50,
  limits: {
    reported: 3,
    blocked: 5,
    problems: 2,
    cancelled: 5,
    same_person: 5,
    refused_texts: 10,
    wrong_codes: 10,
  },
} as const;
export type SignalKind = keyof typeof SIGNAL_RULES.limits;

/** A report that is open for longer is marked on the dashboard (D1). */
export const LATE_REPORT_DAYS = 90;
