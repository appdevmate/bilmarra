/**
 * Phase 5: item requests and fee agreement (SPEC 10, 11, 22-D, 22-E;
 * docs/plans/phase-5-plan.md, docs/adr/0008).
 *
 * Clients never write `trip_requests` or its `offers` (firestore.rules).
 * Every move goes through this file, inside a transaction that reads the
 * request, the open offer and the trip again, so two accepts, an accept and
 * a cancel, or two requests taking the last place cannot both win.
 *
 * State table (plan section 3):
 *   (new)                                  -> submitted       createRequest (offer 1 = suggested fee)
 *   submitted                              -> reviewing       traveler opens it (markRequestSeen)
 *   submitted | reviewing | negotiating    -> negotiating     makeOffer by the side that did NOT make the open offer
 *   submitted | reviewing | negotiating    -> quote_accepted  acceptOffer by the side that did NOT make the open offer
 *   submitted | reviewing | negotiating    -> rejected        traveler (declineRequest) or system (trip_full)
 *   submitted | reviewing | negotiating    -> cancelled       customer (cancelRequest) or system
 *   submitted | reviewing | negotiating    -> expired         system (offer expired, trip ended)
 *   quote_accepted                         -> cancelled       only together with its order (order_writes.ts)
 *   quote_accepted                                            the order (same id) carries on from here (Phase 7,
 *                                                             docs/order-state-machine.md); it stays quote_accepted
 *                                                             after the order completed, so always look at orderStatus
 *   rejected | cancelled | expired                            final
 *
 * Making an offer counts as approving it (owner decision D2): the fee is
 * agreed when the other side accepts that offer.
 */
import {
  DocumentData,
  DocumentReference,
  DocumentSnapshot,
  FieldPath,
  FieldValue,
  QueryDocumentSnapshot,
  Timestamp,
  Transaction,
} from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";

import { isAvailable, readPerson, requireActive } from "./account_status";
import { requireUid } from "./auth_guard";
import {
  BLOCKED_LINK_HOSTS,
  DECLINE_REASONS,
  DEFAULT_POLICY_VERSIONS,
  DELIVERY_METHODS,
  DeclineReason,
  DeliveryMethod,
  LIVE_REQUEST_STATUSES,
  OPEN_REQUEST_STATUSES,
  IMAGE_LIMITS,
  REQUEST_LIMITS,
  RequestStatus,
} from "./config";
import { blockRef, closeChat, conversationRef, newConversation } from "./conversations";
import { errorCode } from "./errors";
import { adminAuth, bucket, db } from "./firebase";
import { checkWords, systemReport } from "./moderation";
import { NotificationType, notify } from "./notify";
import { ORDER_STATUSES, SystemEvent, isFinalOrder } from "./order_moves";
import { CLOSED, SYSTEM_CLOSE_REASON, applySystemEvent, createOrder, orderRef } from "./order_writes";
import { UPLOAD_PREFIXES, clearSlot, deletePhoto, preparePhoto, savePhoto } from "./images";
import { isVisibleStatus, toDate } from "./public_trip";
import { enforceRateLimit } from "./rate_limit";
import { refuseRejoin } from "./rejoin";
import { hasContactInfo, hasContactOrLink } from "./validation";

const HOUR_MS = 60 * 60 * 1000;
const ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;

export type Role = "customer" | "traveler";
type Actor = Role | "system";

function invalid(field: string): HttpsError {
  return new HttpsError("invalid-argument", `invalid-${field}`);
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isWhole(value: unknown, min: number, max: number): value is number {
  return typeof value === "number" && Number.isInteger(value) && value >= min && value <= max;
}

function checkKeys(data: Record<string, unknown>, allowed: readonly string[]): void {
  for (const key of Object.keys(data)) {
    if (!allowed.includes(key)) throw invalid(key);
  }
}

function isOpen(status: unknown): boolean {
  return typeof status === "string" && (OPEN_REQUEST_STATUSES as readonly string[]).includes(status);
}

export function isLive(status: unknown): boolean {
  return typeof status === "string" && (LIVE_REQUEST_STATUSES as readonly string[]).includes(status);
}

/** Optional free text: trimmed, limited, no contact details or links. */
function optionalText(value: unknown, field: string, max: number): string | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== "string") throw invalid(field);
  const trimmed = value.trim().replace(/[ \t]+/g, " ");
  if (trimmed.length > max) throw invalid(field);
  if (hasContactOrLink(trimmed)) throw new HttpsError("invalid-argument", "contact-info");
  return trimmed.length === 0 ? null : trimmed;
}

// ------------------------------------------------------------ product link

/** True when `host` is `domain` or one of its subdomains. */
function hostMatches(host: string, domain: string): boolean {
  return host === domain || host.endsWith(`.${domain}`);
}

/**
 * Checks an optional product link (plan section 4). Returns the cleaned
 * link or throws `invalid-productUrl`. The server never opens the link.
 */
export function parseProductUrl(value: unknown): string | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== "string") throw invalid("productUrl");
  const raw = value.trim();
  if (raw.length === 0) return null;
  if (raw.length > REQUEST_LIMITS.urlMax || /\s/.test(raw)) throw invalid("productUrl");
  let url: URL;
  try {
    url = new URL(raw);
  } catch {
    throw invalid("productUrl");
  }
  // A trailing dot ("wa.me.") is the same host: remove it before the block
  // list check. An empty label ("shop..com") is refused.
  const host = url.hostname.toLowerCase().replace(/\.+$/, "");
  const bad =
    host.split(".").some((label) => label.length === 0) ||
    url.protocol !== "https:" ||
    url.username !== "" ||
    url.password !== "" ||
    (url.port !== "" && url.port !== "443") ||
    host.length === 0 ||
    !host.includes(".") ||
    /^[0-9.]+$/.test(host) || // IPv4
    host.startsWith("[") || // IPv6
    host.split(".").some((label) => label.startsWith("xn--")) || // punycode
    BLOCKED_LINK_HOSTS.some((domain) => hostMatches(host, domain)) ||
    hasContactInfo(decodeSafe(raw));
  if (bad) throw invalid("productUrl");
  return url.toString();
}

function decodeSafe(text: string): string {
  try {
    return decodeURIComponent(text);
  } catch {
    return text;
  }
}

// ------------------------------------------------------------------ input

export interface RequestInput {
  tripId: string;
  itemName: string;
  description: string | null;
  quantity: number;
  estimatedPriceQar: number;
  maxBudgetQar: number;
  suggestedFeeQar: number;
  productUrl: string | null;
  brand: string | null;
  altAllowed: boolean;
  deliveryMethod: DeliveryMethod;
  instructions: string | null;
  hasPhoto: boolean;
}

/** The only keys a client may send to createRequest. */
export const REQUEST_INPUT_KEYS = [
  "tripId",
  "itemName",
  "description",
  "quantity",
  "estimatedPriceQar",
  "maxBudgetQar",
  "suggestedFeeQar",
  "productUrl",
  "brand",
  "altAllowed",
  "deliveryMethod",
  "instructions",
  "hasPhoto",
  "allowedItemConfirmed",
] as const;

/**
 * Validates createRequest input (owner decision D1). Refuses unknown keys,
 * so status, agreedFeeQar, customerId and the like can never be set.
 */
export function parseRequestInput(data: unknown): RequestInput {
  if (!isRecord(data)) throw invalid("input");
  checkKeys(data, REQUEST_INPUT_KEYS);
  const L = REQUEST_LIMITS;

  if (typeof data.tripId !== "string" || !ID_PATTERN.test(data.tripId)) throw invalid("tripId");
  if (data.allowedItemConfirmed !== true) throw invalid("allowedItemConfirmed");

  if (typeof data.itemName !== "string") throw invalid("itemName");
  const itemName = data.itemName.trim().replace(/\s+/g, " ");
  if (itemName.length < L.itemNameMin || itemName.length > L.itemNameMax) throw invalid("itemName");
  if (hasContactOrLink(itemName)) throw new HttpsError("invalid-argument", "contact-info");

  const description = optionalText(data.description, "description", L.descriptionMax);
  const brand = optionalText(data.brand, "brand", L.brandMax);
  const instructions = optionalText(data.instructions, "instructions", L.instructionsMax);

  if (!isWhole(data.quantity, L.quantityMin, L.quantityMax)) throw invalid("quantity");
  if (!isWhole(data.estimatedPriceQar, L.priceMinQar, L.priceMaxQar)) {
    throw invalid("estimatedPriceQar");
  }
  if (!isWhole(data.maxBudgetQar, data.estimatedPriceQar, L.priceMaxQar)) {
    throw invalid("maxBudgetQar");
  }
  if (!isWhole(data.suggestedFeeQar, L.feeMinQar, L.feeMaxQar)) throw invalid("suggestedFeeQar");
  if (typeof data.altAllowed !== "boolean") throw invalid("altAllowed");
  if (
    typeof data.deliveryMethod !== "string" ||
    !(DELIVERY_METHODS as readonly string[]).includes(data.deliveryMethod)
  ) {
    throw invalid("deliveryMethod");
  }
  if (data.hasPhoto !== undefined && typeof data.hasPhoto !== "boolean") throw invalid("hasPhoto");

  return {
    tripId: data.tripId,
    itemName,
    description,
    quantity: data.quantity,
    estimatedPriceQar: data.estimatedPriceQar,
    maxBudgetQar: data.maxBudgetQar,
    suggestedFeeQar: data.suggestedFeeQar,
    productUrl: parseProductUrl(data.productUrl),
    brand,
    altAllowed: data.altAllowed,
    deliveryMethod: data.deliveryMethod as DeliveryMethod,
    instructions,
    hasPhoto: data.hasPhoto === true,
  };
}

export function parseRequestId(data: Record<string, unknown>): string {
  if (typeof data.requestId !== "string" || !ID_PATTERN.test(data.requestId)) {
    throw invalid("requestId");
  }
  return data.requestId;
}

function parseOfferId(value: unknown): string {
  if (typeof value !== "string" || !ID_PATTERN.test(value)) throw invalid("offerId");
  return value;
}

// ---------------------------------------------------------------- helpers

/** Public summary of a person copied onto a request. Never phone or email. */
export function personSummary(profile: Record<string, unknown>): DocumentData {
  return {
    displayName: profile.displayName ?? "",
    photoPath: profile.photoPath ?? null,
    verificationLevel: profile.verificationLevel ?? 0,
    isTrustedTraveler: profile.isTrustedTraveler === true,
    ratingAvg: profile.ratingAvg ?? 0,
    ratingCount: profile.ratingCount ?? 0,
    customerRatingAvg: profile.customerRatingAvg ?? 0,
    customerRatingCount: profile.customerRatingCount ?? 0,
  };
}

/** What a deleted person leaves on a request: no name, no photo. */
export const DELETED_PERSON: DocumentData = {
  displayName: null,
  photoPath: null,
  verificationLevel: 0,
  deleted: true,
};

/** The trip fields copied onto a request (the page shows them). */
export function tripSummaryFrom(data: DocumentData): DocumentData {
  const trip = data as Record<string, unknown>;
  const dest = (trip.destination ?? {}) as Record<string, unknown>;
  return {
    placeId: dest.placeId ?? null,
    placeName: dest.name ?? null,
    category: trip.category ?? null,
    departureAt: trip.departureAt ?? null,
    expectedReturnAt: trip.expectedReturnAt ?? null,
    traveler: personSummary((trip.travelerSummary ?? {}) as Record<string, unknown>),
  };
}

export function roleOf(data: DocumentData, uid: string): Role | null {
  if (data.customerId === uid) return "customer";
  if (data.travelerId === uid) return "traveler";
  return null;
}

/** Audit entry for a request move. No item text, notes or names. */
function audit(
  tx: Transaction,
  requestId: string,
  tripId: string,
  from: RequestStatus | null,
  to: RequestStatus,
  actor: Actor,
  feeQar: number | null = null,
  actorUid: string | null = null,
  reason: string | null = null,
): void {
  // actorUid (BLM-R-0018) is for admins only: audit_log is never readable
  // from the app. `reason` keeps the real cause of a neutral close (block).
  tx.create(db().collection("audit_log").doc(), {
    type: "request_status",
    requestId,
    tripId,
    from,
    to,
    actor,
    actorUid,
    reason,
    feeQar,
    at: FieldValue.serverTimestamp(),
  });
}

/** One list entry about a request. `event` makes the id. */
function tell(
  tx: Transaction,
  requestId: string,
  data: DocumentData,
  role: Role,
  type: NotificationType,
  event: string,
  deadlineAt?: Date | null,
): void {
  notify(tx, {
    id: `request_${requestId}_${event}_${role}`,
    uid: String(role === "customer" ? data.customerId : data.travelerId),
    type,
    params: { requestId, ...(deadlineAt ? { deadlineAt: deadlineAt.getTime() } : {}) },
  });
}

function offerExpiry(now: Date, trip: DocumentData): Date {
  const lifetime = now.getTime() + REQUEST_LIMITS.offerLifetimeHours * HOUR_MS;
  const ret = toDate(trip.expectedReturnAt);
  return new Date(ret ? Math.min(lifetime, ret.getTime()) : lifetime);
}

function tripHasRoom(trip: DocumentData): boolean {
  const cap = (trip.capacity ?? {}) as Record<string, unknown>;
  return Number(trip.acceptedRequests ?? 0) < Number(cap.maxRequests ?? 0);
}

function tripOpenForRequests(trip: DocumentData | undefined, now: Date): trip is DocumentData {
  if (!trip || !isVisibleStatus(trip.status)) return false;
  const ret = toDate(trip.expectedReturnAt);
  return ret !== null && ret.getTime() > now.getTime();
}

export const requestPhotoPath = (requestId: string): string => `request_photos/${requestId}.jpg`;

async function guidelinesVersion(): Promise<string> {
  const settings = await db().collection("app_settings").doc("public").get();
  const versions = settings.get("policyVersions") as Record<string, unknown> | undefined;
  const v = versions?.guidelines;
  return typeof v === "string" && v.length > 0 ? v : DEFAULT_POLICY_VERSIONS.guidelines;
}

// --------------------------------------------------------- createRequest

/**
 * createRequest: a customer asks the traveler of a trip to bring an item.
 * Needs a profile that is not suspended and a phone on the Auth account
 * (Phase 2 decision D3). The caps, the trip and the profile are checked in
 * the same transaction that writes the request and offer 1.
 */
export async function createRequestHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ requestId: string }> {
  const uid = requireUid(request);
  const input = parseRequestInput(request.data);
  await enforceRateLimit(uid, "createRequest", now);
  const user = await adminAuth().getUser(uid);
  if (!user.phoneNumber) throw new HttpsError("failed-precondition", "phone-required");
  await refuseRejoin(user);
  const texts = [input.itemName, input.description, input.brand, input.instructions];
  const wordsToCheck = await checkWords(texts);
  // The photo is checked and re-encoded (no metadata) before anything is
  // written, and stored at the request path; the Storage rule lets only the
  // two people read it once the request names it (Phase 6, decision D4).
  const photo = input.hasPhoto
    ? await preparePhoto(
        "request",
        uid,
        {
          maxBytes: REQUEST_LIMITS.photoMaxBytes,
          maxAgeHours: REQUEST_LIMITS.uploadSlotMaxAgeHours,
          maxSide: IMAGE_LIMITS.maxSide,
        },
        now,
      )
    : null;
  const version = await guidelinesVersion();

  const firestore = db();
  const requestRef = firestore.collection("trip_requests").doc();
  if (photo) await savePhoto(requestPhotoPath(requestRef.id), photo.jpeg);
  const offerRef = requestRef.collection("offers").doc();
  const tripRef = firestore.collection("trips").doc(input.tripId);
  const mine = firestore.collection("trip_requests").where("customerId", "==", uid);
  const openStatuses = [...OPEN_REQUEST_STATUSES];

  const write = firestore.runTransaction(async (tx) => {
    const tripFirst = await tx.get(tripRef);
    const travelerOfTrip = String(tripFirst.get("travelerId") ?? "");
    const [profile, trip, myOpen, mineOnTrip, waiting, iBlocked, blockedMe, traveler] = await Promise.all([
      readPerson(tx, uid),
      Promise.resolve(tripFirst),
      tx.get(mine.where("status", "in", openStatuses)),
      tx.get(mine.where("tripId", "==", input.tripId)),
      tx.get(
        firestore
          .collection("trip_requests")
          .where("tripId", "==", input.tripId)
          .where("status", "in", openStatuses),
      ),
      tx.get(blockRef(uid, travelerOfTrip || "none")),
      tx.get(blockRef(travelerOfTrip || "none", uid)),
      readPerson(tx, travelerOfTrip || "none"),
    ]);
    const customer = requireActive(profile);
    const tripData = trip.data();
    if (!trip.exists || !tripData) throw new HttpsError("not-found", "trip-not-found");
    const travelerId = String(tripData.travelerId);
    if (travelerId === uid) throw new HttpsError("failed-precondition", "own-trip");
    if (!tripOpenForRequests(tripData, now)) throw new HttpsError("failed-precondition", "trip-closed");
    // Block (D3): neither person can send the other a request. The same
    // answer as a closed trip, so a block is never revealed.
    // The same for a suspended traveler whose trips are still being closed.
    if (iBlocked.exists || blockedMe.exists || traveler.suspended) throw new HttpsError("failed-precondition", "trip-closed");
    if (tripData.isInternational === true) throw new HttpsError("failed-precondition", "international-disabled");
    if (!tripHasRoom(tripData)) throw new HttpsError("failed-precondition", "trip-full");
    const methods = Array.isArray(tripData.deliveryMethods) ? (tripData.deliveryMethods as unknown[]) : [];
    if (!methods.includes(input.deliveryMethod)) throw invalid("deliveryMethod");

    const onTrip = mineOnTrip.docs.map((d) => d.data());
    // Only a traveler decline blocks a repeat request; system closes do not.
    if (onTrip.some((r) => r.status === "rejected" && r.closeReason === "declined")) {
      throw new HttpsError("failed-precondition", "declined-before");
    }
    if (onTrip.filter((r) => isOpen(r.status)).length >= REQUEST_LIMITS.maxOpenPerCustomerPerTrip) {
      throw new HttpsError("already-exists", "open-request-on-trip");
    }
    if (myOpen.size >= REQUEST_LIMITS.maxOpenPerCustomer) {
      throw new HttpsError("resource-exhausted", "open-requests-limit");
    }
    if (waiting.size >= REQUEST_LIMITS.maxWaitingPerTrip) {
      throw new HttpsError("resource-exhausted", "trip-waiting-limit");
    }

    const expiresAt = Timestamp.fromDate(offerExpiry(now, tripData));
    tx.create(requestRef, {
      tripId: input.tripId,
      customerId: uid,
      travelerId: travelerId,
      participantIds: [uid, travelerId],
      item: {
        name: input.itemName,
        description: input.description,
        quantity: input.quantity,
        brand: input.brand,
        url: input.productUrl,
        imagePath: photo ? requestPhotoPath(requestRef.id) : null,
        altAllowed: input.altAllowed,
      },
      estimatedPriceQar: input.estimatedPriceQar,
      maxBudgetQar: input.maxBudgetQar,
      deliveryMethod: input.deliveryMethod,
      instructions: input.instructions,
      status: "submitted",
      closeReason: null,
      declineReason: null,
      openOfferId: offerRef.id,
      openOfferBy: "customer",
      currentFeeQar: input.suggestedFeeQar,
      openOfferExpiresAt: expiresAt,
      agreedFeeQar: null,
      offerCount: 1,
      allowedItemConfirmed: { guidelinesVersion: version, at: FieldValue.serverTimestamp() },
      tripSummary: tripSummaryFrom(tripData),
      customerSummary: personSummary(customer),
      isSample: false,
      // For the clean-up job (retention.ts): when it ended, with or without
      // an order, and whether the private texts and photos are still here.
      endedAt: null,
      detailsKept: true,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
      agreedAt: null,
      closedAt: null,
    });
    tx.create(offerRef, {
      byUid: uid,
      byRole: "customer",
      feeQar: input.suggestedFeeQar,
      note: null,
      status: "open",
      expiresAt,
      createdAt: FieldValue.serverTimestamp(),
      closedAt: null,
    });
    // The chat exists (empty, open) from the first moment (plan v2.1 D1).
    tx.create(conversationRef(requestRef.id), newConversation(requestRef.id, { tripId: input.tripId, customerId: uid, travelerId }));
    audit(tx, requestRef.id, input.tripId, null, "submitted", "customer", input.suggestedFeeQar, uid);
    tell(tx, requestRef.id, { travelerId }, "traveler", "new_request", "new");
    if (wordsToCheck.length > 0) {
      systemReport(tx, {
        targetType: "request",
        targetId: requestRef.id,
        reportedUid: uid,
        texts,
        words: wordsToCheck,
        photoPath: photo ? requestPhotoPath(requestRef.id) : null,
      });
    }
  });
  try {
    await write;
  } catch (error) {
    if (photo) await deletePhoto(requestPhotoPath(requestRef.id));
    throw error;
  }
  if (photo) await clearSlot(photo);
  logger.info("request created", { requestId: requestRef.id });
  return { requestId: requestRef.id };
}

// ------------------------------------------------------- party actions

interface PartyContext {
  ref: DocumentReference;
  data: DocumentData;
  status: RequestStatus;
  role: Role;
  tripRef: DocumentReference;
}

/**
 * Reads the request and the caller's profile in the transaction. A request
 * the caller is not a party of looks the same as a missing one.
 */
async function readAsParty(tx: Transaction, uid: string, requestId: string): Promise<PartyContext> {
  const firestore = db();
  const ref = firestore.collection("trip_requests").doc(requestId);
  const [snap, profile] = await Promise.all([tx.get(ref), readPerson(tx, uid)]);
  requireActive(profile);
  const data = snap.data();
  const role = data ? roleOf(data, uid) : null;
  if (!snap.exists || !data || !role) throw new HttpsError("not-found", "request-not-found");
  return {
    ref,
    data,
    status: data.status as RequestStatus,
    role,
    tripRef: firestore.collection("trips").doc(String(data.tripId)),
  };
}

function closeOpenOffer(
  tx: Transaction,
  request: DocumentReference,
  data: DocumentData,
  status: "countered" | "expired" | "closed" | "accepted",
): void {
  if (typeof data.openOfferId === "string" && data.openOfferId.length > 0) {
    // merge: a missing offer document (broken data) must not fail the
    // whole move (decline, cancel, trip close, suspension, deletion). The
    // app ignores an offer without byRole and feeQar.
    tx.set(
      request.collection("offers").doc(data.openOfferId),
      { status, closedAt: FieldValue.serverTimestamp() },
      { merge: true },
    );
  }
}

/** Fields that end a request (no open offer any more). */
function closedFields(status: RequestStatus, reason: string): DocumentData {
  return {
    status,
    closeReason: reason,
    openOfferId: null,
    openOfferBy: null,
    openOfferExpiresAt: null,
    updatedAt: FieldValue.serverTimestamp(),
    closedAt: FieldValue.serverTimestamp(),
    endedAt: FieldValue.serverTimestamp(),
  };
}

/** makeOffer: the side that did not make the open offer counters it. */
export async function makeOfferHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ offerId: string }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId", "feeQar", "note", "replacesOfferId"]);
  const requestId = parseRequestId(request.data);
  const replacesOfferId = parseOfferId(request.data.replacesOfferId);
  const feeQar = request.data.feeQar;
  if (!isWhole(feeQar, REQUEST_LIMITS.feeMinQar, REQUEST_LIMITS.feeMaxQar)) throw invalid("feeQar");
  const note = optionalText(request.data.note, "note", REQUEST_LIMITS.offerNoteMax);
  await enforceRateLimit(uid, "makeOffer", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, requestId);
    const otherId = String(ctx.role === "customer" ? ctx.data.travelerId : ctx.data.customerId);
    const [tripSnap, otherProfile] = await Promise.all([
      tx.get(ctx.tripRef),
      readPerson(tx, otherId),
    ]);
    const trip = tripSnap.data();
    if (!isOpen(ctx.status)) throw new HttpsError("failed-precondition", "not-open");
    // Same as accept: no new offer to someone suspended or deleted (the
    // suspension trigger closes the request soon after anyway).
    if (!isAvailable(otherProfile)) {
      throw new HttpsError("failed-precondition", "other-unavailable");
    }
    if (ctx.data.openOfferBy === ctx.role) throw new HttpsError("failed-precondition", "own-offer");
    if (ctx.data.openOfferId !== replacesOfferId) throw new HttpsError("aborted", "offer-changed");
    const expiry = toDate(ctx.data.openOfferExpiresAt);
    if (!expiry || expiry.getTime() <= now.getTime()) throw new HttpsError("failed-precondition", "offer-expired");
    if (Number(ctx.data.offerCount ?? 0) >= REQUEST_LIMITS.maxOffersPerRequest) {
      throw new HttpsError("resource-exhausted", "offers-limit");
    }
    if (!tripOpenForRequests(trip, now)) throw new HttpsError("failed-precondition", "trip-closed");

    const offerRef = ctx.ref.collection("offers").doc();
    const expiresAt = Timestamp.fromDate(offerExpiry(now, trip));
    closeOpenOffer(tx, ctx.ref, ctx.data, "countered");
    tx.create(offerRef, {
      byUid: uid,
      byRole: ctx.role,
      feeQar,
      note,
      status: "open",
      expiresAt,
      createdAt: FieldValue.serverTimestamp(),
      closedAt: null,
    });
    tx.update(ctx.ref, {
      status: "negotiating",
      openOfferId: offerRef.id,
      openOfferBy: ctx.role,
      currentFeeQar: feeQar,
      openOfferExpiresAt: expiresAt,
      offerCount: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    });
    if (ctx.status !== "negotiating") {
      audit(tx, requestId, String(ctx.data.tripId), ctx.status, "negotiating", ctx.role, feeQar, uid);
    }
    tell(tx, requestId, ctx.data, ctx.role === "customer" ? "traveler" : "customer", "new_offer", offerRef.id);
    return { offerId: offerRef.id };
  });
}

/**
 * acceptOffer: the side that did not make the open offer accepts it. The
 * agreed fee is recorded and the trip's accepted count goes up in the same
 * transaction. When the trip becomes full, its other open requests close.
 */
export async function acceptOfferHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: RequestStatus; agreedFeeQar: number }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId", "offerId", "feeQar"]);
  const requestId = parseRequestId(request.data);
  const offerId = parseOfferId(request.data.offerId);
  const feeQar = request.data.feeQar;
  if (!isWhole(feeQar, REQUEST_LIMITS.feeMinQar, REQUEST_LIMITS.feeMaxQar)) throw invalid("feeQar");
  await enforceRateLimit(uid, "acceptOffer", now);

  const firestore = db();
  return firestore.runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, requestId);
    // A repeated accept of the same offer does nothing the second time.
    if (ctx.status === "quote_accepted" && ctx.data.acceptedOfferId === offerId) {
      return { status: "quote_accepted" as RequestStatus, agreedFeeQar: Number(ctx.data.agreedFeeQar) };
    }
    if (!isOpen(ctx.status)) throw new HttpsError("failed-precondition", "not-open");
    if (ctx.data.openOfferId !== offerId) throw new HttpsError("aborted", "offer-changed");
    const offerRef = ctx.ref.collection("offers").doc(offerId);
    const otherId = String(ctx.role === "customer" ? ctx.data.travelerId : ctx.data.customerId);
    const [offerSnap, tripSnap, otherProfile] = await Promise.all([
      tx.get(offerRef),
      tx.get(ctx.tripRef),
      readPerson(tx, otherId),
    ]);
    const offer = offerSnap.data();
    if (!offer || offer.status !== "open") throw new HttpsError("aborted", "offer-changed");
    if (offer.byRole === ctx.role || offer.byUid === uid) {
      throw new HttpsError("failed-precondition", "own-offer");
    }
    if (offer.feeQar !== feeQar) throw new HttpsError("aborted", "offer-changed");
    const expiry = toDate(offer.expiresAt);
    if (!expiry || expiry.getTime() <= now.getTime()) throw new HttpsError("failed-precondition", "offer-expired");
    if (!isAvailable(otherProfile)) {
      throw new HttpsError("failed-precondition", "other-unavailable");
    }
    const trip = tripSnap.data();
    if (!tripOpenForRequests(trip, now)) throw new HttpsError("failed-precondition", "trip-closed");
    if (!tripHasRoom(trip)) throw new HttpsError("failed-precondition", "trip-full");

    // Reads first (Firestore transactions need every read before a write).
    const accepted = Number(trip.acceptedRequests ?? 0) + 1;
    const full = accepted >= Number((trip.capacity as Record<string, unknown>).maxRequests);
    const others = full
      ? (
          await tx.get(
            firestore
              .collection("trip_requests")
              .where("tripId", "==", ctx.data.tripId)
              .where("status", "in", [...OPEN_REQUEST_STATUSES]),
          )
        ).docs.filter((d) => d.id !== requestId)
      : [];

    tx.update(offerRef, { status: "accepted", closedAt: FieldValue.serverTimestamp() });
    // Phase 7: the order starts in the same transaction (M1, M2).
    const created = createOrder(tx, {
      orderId: requestId,
      request: ctx.data,
      agreedFeeQar: Number(offer.feeQar),
      tripDepartureAt: toDate(trip.departureAt),
      tripReturnAt: toDate(trip.expectedReturnAt) ?? now,
      acceptedBy: ctx.role,
      actorUid: uid,
      now,
    });
    tx.update(ctx.ref, {
      status: "quote_accepted",
      orderStatus: created.status,
      agreedFeeQar: Number(offer.feeQar),
      acceptedOfferId: offerId,
      openOfferId: null,
      openOfferBy: null,
      openOfferExpiresAt: null,
      agreedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.update(ctx.tripRef, { acceptedRequests: accepted, updatedAt: FieldValue.serverTimestamp() });
    audit(tx, requestId, String(ctx.data.tripId), ctx.status, "quote_accepted", ctx.role, Number(offer.feeQar), uid);
    if (ctx.role === "traveler") tell(tx, requestId, ctx.data, "customer", "offer_accepted", "agreed");
    else tell(tx, requestId, ctx.data, "traveler", "confirm_order", "agreed", created.deadlineAt);
    for (const doc of others) {
      const data = doc.data();
      closeOpenOffer(tx, doc.ref, data, "closed");
      tx.update(doc.ref, closedFields("rejected", "trip_full"));
      closeChat(tx, doc.id, data);
      audit(tx, doc.id, String(ctx.data.tripId), data.status as RequestStatus, "rejected", "system");
      tell(tx, doc.id, data, "customer", "request_rejected", "end");
    }
    return { status: "quote_accepted" as RequestStatus, agreedFeeQar: Number(offer.feeQar) };
  });
}

/** declineRequest: the traveler says no (optional reason from a list). */
export async function declineRequestHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: RequestStatus }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId", "reason"]);
  const requestId = parseRequestId(request.data);
  const reason = request.data.reason;
  if (
    reason !== undefined &&
    reason !== null &&
    (typeof reason !== "string" || !(DECLINE_REASONS as readonly string[]).includes(reason))
  ) {
    throw invalid("reason");
  }
  await enforceRateLimit(uid, "declineRequest", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, requestId);
    if (ctx.role !== "traveler") throw new HttpsError("permission-denied", "traveler-only");
    if (ctx.status === "rejected" && ctx.data.closeReason === "declined") {
      return { status: "rejected" as RequestStatus };
    }
    if (!isOpen(ctx.status)) throw new HttpsError("failed-precondition", "not-open");
    closeOpenOffer(tx, ctx.ref, ctx.data, "closed");
    tx.update(ctx.ref, {
      ...closedFields("rejected", "declined"),
      declineReason: (reason as DeclineReason | undefined) ?? null,
    });
    closeChat(tx, requestId, ctx.data);
    audit(tx, requestId, String(ctx.data.tripId), ctx.status, "rejected", "traveler", null, uid);
    tell(tx, requestId, ctx.data, "customer", "request_rejected", "end");
    return { status: "rejected" as RequestStatus };
  });
}

/**
 * cancelRequest: the customer withdraws an open request. An agreed request
 * is an order: cancelOrder (Phase 7) checks the order's stage.
 */
export async function cancelRequestHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: RequestStatus }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId"]);
  const requestId = parseRequestId(request.data);
  await enforceRateLimit(uid, "cancelRequest", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, requestId);
    if (ctx.status === "cancelled" && ctx.data.closeReason === `by_${ctx.role}`) {
      return { status: "cancelled" as RequestStatus };
    }
    if (isOpen(ctx.status)) {
      if (ctx.role !== "customer") throw new HttpsError("permission-denied", "customer-only");
      closeOpenOffer(tx, ctx.ref, ctx.data, "closed");
      tx.update(ctx.ref, closedFields("cancelled", "by_customer"));
    } else if (ctx.status === "quote_accepted") {
      throw new HttpsError("failed-precondition", "use-order");
    } else {
      throw new HttpsError("failed-precondition", "not-cancellable");
    }
    closeChat(tx, requestId, ctx.data);
    audit(tx, requestId, String(ctx.data.tripId), ctx.status, "cancelled", ctx.role, null, uid);
    tell(tx, requestId, ctx.data, "traveler", "request_closed", "end");
    return { status: "cancelled" as RequestStatus };
  });
}

/** markRequestSeen: the traveler opened the request (submitted -> reviewing). */
export async function markRequestSeenHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: RequestStatus }> {
  const uid = requireUid(request);
  if (!isRecord(request.data)) throw invalid("input");
  checkKeys(request.data, ["requestId"]);
  const requestId = parseRequestId(request.data);
  await enforceRateLimit(uid, "markRequestSeen", now);

  return db().runTransaction(async (tx) => {
    const ctx = await readAsParty(tx, uid, requestId);
    if (ctx.role !== "traveler" || ctx.status !== "submitted") return { status: ctx.status };
    tx.update(ctx.ref, { status: "reviewing", updatedAt: FieldValue.serverTimestamp() });
    audit(tx, requestId, String(ctx.data.tripId), "submitted", "reviewing", "traveler", null, uid);
    return { status: "reviewing" as RequestStatus };
  });
}

// ------------------------------------------------------- scheduled job

export interface RequestJobResult {
  expired: number;
  slotsCleared: number;
}

/**
 * Part of the 15-minute job: open requests whose open offer expired become
 * expired (offer too). Each request moves in its own transaction that reads
 * it again and skips it when the offer is no longer open. Then upload slots
 * older than a day are removed.
 */
export async function runRequestLifecycle(now: Date = new Date(), pageSize = 200): Promise<RequestJobResult> {
  const firestore = db();
  const result: RequestJobResult = { expired: 0, slotsCleared: 0 };
  const nowTs = Timestamp.fromDate(now);
  for (const status of OPEN_REQUEST_STATUSES) {
    for (let pass = 0; pass < 50; pass++) {
      const snap = await firestore
        .collection("trip_requests")
        .where("status", "==", status)
        .where("openOfferExpiresAt", "<=", nowTs)
        .orderBy("openOfferExpiresAt")
        .limit(pageSize)
        .get();
      if (snap.empty) break;
      let moved = 0;
      for (const doc of snap.docs) {
        const done = await firestore.runTransaction(async (tx) => {
          const fresh = await tx.get(doc.ref);
          const data = fresh.data();
          if (!data || !isOpen(data.status)) return false;
          const expiry = toDate(data.openOfferExpiresAt);
          if (!expiry || expiry.getTime() > now.getTime()) return false;
          // The request expires even when its offer document is missing or
          // already closed (broken data), so one bad request can never stop
          // the job: it would otherwise come first in every run.
          const offerId: unknown = data.openOfferId;
          if (typeof offerId === "string" && offerId.length > 0) {
            const offer = await tx.get(doc.ref.collection("offers").doc(offerId));
            if (offer.exists && offer.get("status") === "open") {
              closeOpenOffer(tx, doc.ref, data, "expired");
            }
          }
          tx.update(doc.ref, closedFields("expired", "offer_expired"));
          closeChat(tx, doc.id, data);
          audit(tx, doc.id, String(data.tripId), data.status as RequestStatus, "expired", "system");
          tell(tx, doc.id, data, "customer", "request_expired", "end");
          tell(tx, doc.id, data, "traveler", "request_expired", "end");
          return true;
        });
        if (done) {
          result.expired++;
          moved++;
        }
      }
      if (snap.size < pageSize || moved === 0) break;
    }
  }

  try {
    const files = (await Promise.all(UPLOAD_PREFIXES.map((prefix) => bucket().getFiles({ prefix })))).flatMap(
      ([found]) => found,
    );
    for (const file of files) {
      const created = Date.parse(String(file.metadata?.timeCreated ?? ""));
      if (
        Number.isFinite(created) &&
        now.getTime() - created > REQUEST_LIMITS.uploadSlotMaxAgeHours * HOUR_MS
      ) {
        // Only the old version: a new upload at the same moment stays.
        const gen = Number(file.metadata?.generation ?? Number.NaN);
        await file.delete({ ignoreNotFound: true, ...(Number.isFinite(gen) ? { ifGenerationMatch: gen } : {}) });
        result.slotsCleared++;
      }
    }
  } catch (error) {
    logger.warn("upload slot clean-up failed", { code: errorCode(error) });
  }
  logger.info("request lifecycle run", result);
  return result;
}

// ------------------------------------------------- trip -> requests sync

/**
 * Called by onTripWritten. When a trip leaves published/active (or is
 * removed), its open requests close: cancelled when the trip was cancelled
 * or removed, expired otherwise. The orders of agreed requests follow the
 * "System events" table when the trip was cancelled or removed; expiry and
 * completion of the trip do not touch them. A trip that is full closes its
 * other open requests.
 */
export async function syncTripRequests(tripId: string): Promise<number> {
  const firestore = db();
  const tripRef = firestore.collection("trips").doc(tripId);
  const trip = (await tripRef.get()).data();
  const visible = trip !== undefined && isVisibleStatus(trip.status);
  const full = visible && !tripHasRoom(trip);
  if (visible && !full) return 0;
  const cancelled = trip === undefined || trip.status === "cancelled";
  const statuses = cancelled && !visible ? [...LIVE_REQUEST_STATUSES] : [...OPEN_REQUEST_STATUSES];

  const snap = await firestore
    .collection("trip_requests")
    .where("tripId", "==", tripId)
    .where("status", "in", statuses)
    .get();
  let closed = 0;
  for (const doc of snap.docs) {
    if (isFinalOrder(doc.get("orderStatus"))) continue;
    const done = await firestore.runTransaction(async (tx) => {
      const [fresh, latestTrip] = await Promise.all([tx.get(doc.ref), tx.get(tripRef)]);
      const data = fresh.data();
      if (!data || !isLive(data.status)) return false;
      const t = latestTrip.data();
      const nowVisible = t !== undefined && isVisibleStatus(t.status);
      const nowCancelled = t === undefined || t.status === "cancelled";
      let to: RequestStatus;
      let reason: string;
      let cause: string | null = null;
      if (nowVisible) {
        if (tripHasRoom(t) || !isOpen(data.status)) return false;
        to = "rejected";
        reason = "trip_full";
      } else if (nowCancelled) {
        // Ended by the system or an admin, not by the traveler: customers
        // see the neutral "closed" (Phase 9).
        cause = typeof t?.cancelledBy === "string" ? `trip_${t.cancelledBy}` : null;
        if (!isOpen(data.status)) return systemCancel(tx, doc.ref, data, "trip", { hiddenCause: cause });
        to = "cancelled";
        reason = cause ? CLOSED : "trip_cancelled";
      } else {
        if (!isOpen(data.status)) return false; // the order carries on
        to = "expired";
        reason = "trip_closed";
      }
      closeOpenOffer(tx, doc.ref, data, "closed");
      tx.update(doc.ref, closedFields(to, reason));
      closeChat(tx, doc.id, data);
      audit(tx, doc.id, tripId, data.status as RequestStatus, to, "system", null, null, cause);
      // The traveler ended the trip: only the customer needs to hear it.
      const type = to === "rejected" ? "request_rejected" : to === "expired" ? "request_expired" : "request_closed";
      tell(tx, doc.id, data, "customer", type, "end");
      return true;
    });
    if (done) closed++;
  }
  return closed;
}

// ------------------------------------------------- profile -> requests sync

const RUNNING_ORDER_STATUSES = ORDER_STATUSES.filter((s) => !isFinalOrder(s));

const SUMMARY_FIELDS = [
  "displayName",
  "photoPath",
  "verificationLevel",
  "isTrustedTraveler",
  "ratingAvg",
  "ratingCount",
  "customerRatingAvg",
  "customerRatingCount",
];

/**
 * Open requests and running orders of a person on one side. Two queries, so
 * finished orders (they stay "quote_accepted") are never read: a person can
 * have thousands of them.
 */
export async function liveRequestsOf(uid: string, field: "customerId" | "travelerId"): Promise<QueryDocumentSnapshot[]> {
  const mine = db().collection("trip_requests").where(field, "==", uid);
  const [open, running] = await Promise.all([
    mine.where("status", "in", [...OPEN_REQUEST_STATUSES]).get(),
    mine.where("orderStatus", "in", RUNNING_ORDER_STATUSES).get(),
  ]);
  return [...open.docs, ...running.docs];
}

/**
 * Keeps requests in step with a profile: when the public name, photo or
 * level changes, the copies on open requests and running orders are
 * refreshed. (Suspension: suspension.ts.)
 */
export async function syncUserRequests(
  uid: string,
  before: DocumentData | undefined,
  after: DocumentData | undefined,
): Promise<{ updated: number }> {
  const out = { updated: 0 };
  if (!before || !after || !SUMMARY_FIELDS.some((f) => before[f] !== after[f])) return out;

  const firestore = db();
  for (const field of ["customerId", "travelerId"] as const) {
    for (const doc of await liveRequestsOf(uid, field)) {
      const done = await firestore.runTransaction(async (tx) => {
        const fresh = await tx.get(doc.ref);
        const data = fresh.data();
        if (!data || !isLive(data.status)) return null;
        const profile = await tx.get(firestore.collection("users").doc(uid));
        if (!profile.exists) return null;
        const summary = personSummary(profile.data()!);
        tx.update(
          doc.ref,
          field === "customerId" ? { customerSummary: summary } : { "tripSummary.traveler": summary },
        );
        return "updated" as const;
      });
      if (done === "updated") out.updated++;
    }
  }
  return out;
}

/** The real cause, for admins only (audit_log). */
const EVENT_AUDIT: Record<SystemEvent, string | null> = {
  trip: null,
  block: "blocked",
  suspension: "suspended",
  deletion: null,
};

/**
 * A system event on a live request, inside a transaction (reads first). An
 * open request is cancelled. An agreed one is an order: the "System events"
 * table decides (docs/order-state-machine.md), and a finished order never
 * moves. Returns true when something was cancelled or put on hold.
 */
export async function systemCancel(
  tx: Transaction,
  ref: DocumentReference,
  data: DocumentData,
  event: SystemEvent,
  options: { extra?: DocumentData; actorUid?: string | null; now?: Date; hiddenCause?: string | null } = {},
): Promise<boolean> {
  const { extra, actorUid = null, now = new Date(), hiddenCause = null } = options;
  if (data.status === "quote_accepted") {
    const order = (await tx.get(orderRef(ref.id))).data();
    if (!order) {
      // Broken data only (acceptOffer always makes the order).
      logger.error("agreed request without an order", { requestId: ref.id });
      if (extra) tx.update(ref, extra);
      closeChat(tx, ref.id, data);
      return false;
    }
    return (await applySystemEvent(tx, ref.id, order, { event, now, actorUid, requestExtra: extra, hiddenCause })) !== null;
  }
  closeOpenOffer(tx, ref, data, "closed");
  tx.update(ref, { ...closedFields("cancelled", hiddenCause ? CLOSED : SYSTEM_CLOSE_REASON[event]), ...(extra ?? {}) });
  closeChat(tx, ref.id, data);
  audit(
    tx,
    ref.id,
    String(data.tripId),
    data.status as RequestStatus,
    "cancelled",
    "system",
    null,
    actorUid,
    hiddenCause ?? EVENT_AUDIT[event],
  );
  // Neutral: the same entry as any other close. The person who did it (a
  // block) gets none.
  for (const role of ["customer", "traveler"] as const) {
    const uid: unknown = role === "customer" ? data.customerId : data.travelerId;
    if (uid !== actorUid) tell(tx, ref.id, data, role, "request_closed", "end");
  }
  return true;
}

// ------------------------------------------------- account deletion

/**
 * Account deletion (plan section 4, ADR 0008 retention rule). Runs after
 * the profile is deleted. For every request the user is a party of:
 * open ones are cancelled and orders follow the "System events" table; the
 * user's name and photo are replaced by "Deleted user"; the free text they
 * wrote (item text, instructions, offer notes) are removed. Only ids,
 * statuses, fees and times stay. Paged. The item photos go later
 * (deleteRequestPhotos), after the copies a report or problem needs.
 */
export async function deleteRequestData(uid: string, pageSize = 200): Promise<number> {
  const firestore = db();
  let scrubbed = 0;
  for (const field of ["customerId", "travelerId"] as const) {
    let last: DocumentSnapshot | null = null;
    for (let pass = 0; pass < 100; pass++) {
      let query = firestore
        .collection("trip_requests")
        .where(field, "==", uid)
        .orderBy(FieldPath.documentId())
        .limit(pageSize);
      if (last) query = query.startAfter(last);
      const snap = await query.get();
      if (snap.empty) break;
      for (const doc of snap.docs) {
        const notes = await doc.ref.collection("offers").where("byUid", "==", uid).get();
        await firestore.runTransaction(async (tx) => {
          const fresh = await tx.get(doc.ref);
          const data = fresh.data();
          if (!data) return;
          const scrub: DocumentData =
            field === "customerId"
              ? {
                  customerSummary: DELETED_PERSON,
                  "item.name": null,
                  "item.description": null,
                  "item.brand": null,
                  "item.url": null,
                  "item.imagePath": null,
                  instructions: null,
                }
              : { "tripSummary.traveler": DELETED_PERSON };
          if (isLive(data.status)) {
            await systemCancel(tx, doc.ref, data, "deletion", { extra: scrub });
          } else {
            tx.update(doc.ref, scrub);
          }
          for (const offer of notes.docs) tx.update(offer.ref, { note: null });
        });
        scrubbed++;
      }
      last = snap.docs[snap.docs.length - 1];
      if (snap.size < pageSize) break;
    }
  }
  await bucket()
    .deleteFiles({ prefix: `request_uploads/${uid}/` })
    .catch(() => undefined);
  return scrubbed;
}

/** Account deletion, after preserveEvidence. Safe to run again. */
export async function deleteRequestPhotos(uid: string): Promise<void> {
  const mine = await db().collection("trip_requests").where("customerId", "==", uid).select().get();
  for (const doc of mine.docs) await bucket().file(requestPhotoPath(doc.id)).delete({ ignoreNotFound: true });
}
