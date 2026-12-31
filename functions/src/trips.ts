/**
 * Phase 4: trip publishing and management (SPEC 8, docs/adr/0007).
 *
 * Clients never write `trips` (firestore.rules). Every status change goes
 * through this file, inside a transaction that reads the current status
 * first, so a scheduled expiry and a cancel can never overwrite each other.
 *
 * State table (docs/plans/phase-4-plan.md section 3):
 *   (new)              -> published  publishTrip
 *   published          -> active     scheduled job, departure reached
 *   published | active -> cancelled  owner (cancelTrip) or system (suspension)
 *   active             -> completed  owner (completeTrip)
 *   published          -> completed  owner, once the departure time passed
 *   published | active -> expired    scheduled job, return time passed
 *   cancelled | completed | expired  final
 */
import {
  DocumentData,
  DocumentReference,
  FieldValue,
  Timestamp,
  Transaction,
} from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";

import { readPerson, requireActive } from "./account_status";
import { requireUid } from "./auth_guard";
import {
  AREA_NAMES,
  DELIVERY_METHODS,
  DeliveryMethod,
  INTERNATIONAL_TRIPS_ENABLED,
  OPEN_TRIP_STATUSES,
  QATAR_AREAS,
  TRIP_CATEGORIES,
  TRIP_LIMITS,
  TripCategory,
  TripStatus,
} from "./config";
import { adminAuth, db } from "./firebase";
import { checkWords, systemReport } from "./moderation";
import { buildPublicTrip, toDate } from "./public_trip";
import { AFTER_PURCHASE } from "./order_moves";
import { enforceRateLimit } from "./rate_limit";
import { refuseRejoin } from "./rejoin";
import { hasContactOrLink } from "./validation";

const DAY_MS = 24 * 60 * 60 * 1000;
/** A departure up to this long ago still counts as "now" (clock drift). */
const CLOCK_GRACE_MS = 5 * 60 * 1000;
const ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;

function invalid(field: string): HttpsError {
  return new HttpsError("invalid-argument", `invalid-${field}`);
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isWhole(value: unknown, min: number, max: number): value is number {
  return typeof value === "number" && Number.isInteger(value) && value >= min && value <= max;
}

// ---------------------------------------------------------------- input

export interface TripInput {
  placeId: string;
  category: TripCategory;
  departureAt: Date;
  expectedReturnAt: Date;
  startAreaId: string;
  deliveryMethods: DeliveryMethod[];
  capacity: {
    maxRequests: number;
    smallItemsOnly: boolean;
    noFragile: boolean;
    maxWeightKg: number | null;
  };
  minServiceFeeQar: number;
  notes: string | null;
}

/** The only keys a client may send for a trip. Everything else is refused. */
export const TRIP_INPUT_KEYS = [
  "placeId",
  "category",
  "departureAt",
  "expectedReturnAt",
  "startAreaId",
  "deliveryMethods",
  "capacity",
  "minServiceFeeQar",
  "notes",
  "isInternational",
] as const;

const CAPACITY_KEYS = ["maxRequests", "smallItemsOnly", "noFragile", "maxWeightKg"];

/**
 * Validates trip input (times are epoch milliseconds). Refuses unknown keys,
 * so status, travelerId, travelerSummary, isSample, createdAt and the like
 * can never be set by a client. Throws invalid-argument / failed-precondition.
 */
export function parseTripInput(
  data: unknown,
  now: Date,
  extraKeys: readonly string[] = [],
): TripInput {
  if (!isRecord(data)) throw invalid("input");
  const allowed = new Set<string>([...TRIP_INPUT_KEYS, ...extraKeys]);
  for (const key of Object.keys(data)) {
    if (!allowed.has(key)) throw invalid(key);
  }

  if (data.isInternational !== undefined && data.isInternational !== false) {
    if (data.isInternational === true && !INTERNATIONAL_TRIPS_ENABLED) {
      throw new HttpsError("failed-precondition", "international-disabled");
    }
    throw invalid("isInternational");
  }

  const { placeId, category, startAreaId, minServiceFeeQar } = data;
  if (typeof placeId !== "string" || !ID_PATTERN.test(placeId)) throw invalid("placeId");
  if (typeof category !== "string" || !(TRIP_CATEGORIES as readonly string[]).includes(category)) {
    throw invalid("category");
  }
  if (typeof startAreaId !== "string" || !QATAR_AREAS.includes(startAreaId)) {
    throw invalid("startAreaId");
  }

  if (!isWhole(data.departureAt, 0, Number.MAX_SAFE_INTEGER)) throw invalid("departureAt");
  if (!isWhole(data.expectedReturnAt, 0, Number.MAX_SAFE_INTEGER)) {
    throw invalid("expectedReturnAt");
  }
  const departureAt = new Date(data.departureAt);
  const expectedReturnAt = new Date(data.expectedReturnAt);
  const nowMs = now.getTime();
  if (departureAt.getTime() < nowMs - CLOCK_GRACE_MS) throw invalid("departureAt");
  if (departureAt.getTime() > nowMs + TRIP_LIMITS.maxDaysAhead * DAY_MS) {
    throw invalid("departureAt");
  }
  if (expectedReturnAt.getTime() <= departureAt.getTime()) throw invalid("expectedReturnAt");
  if (expectedReturnAt.getTime() > departureAt.getTime() + TRIP_LIMITS.maxTripDays * DAY_MS) {
    throw invalid("expectedReturnAt");
  }

  const methods = data.deliveryMethods;
  if (!Array.isArray(methods) || methods.length === 0 || methods.length > DELIVERY_METHODS.length) {
    throw invalid("deliveryMethods");
  }
  const cleanMethods: DeliveryMethod[] = [];
  for (const m of methods) {
    if (typeof m !== "string" || !(DELIVERY_METHODS as readonly string[]).includes(m)) {
      throw invalid("deliveryMethods");
    }
    if (!cleanMethods.includes(m as DeliveryMethod)) cleanMethods.push(m as DeliveryMethod);
  }

  const cap = data.capacity;
  if (!isRecord(cap)) throw invalid("capacity");
  for (const key of Object.keys(cap)) {
    if (!CAPACITY_KEYS.includes(key)) throw invalid("capacity");
  }
  if (!isWhole(cap.maxRequests, TRIP_LIMITS.minRequests, TRIP_LIMITS.maxRequests)) {
    throw invalid("maxRequests");
  }
  if (typeof cap.smallItemsOnly !== "boolean" || typeof cap.noFragile !== "boolean") {
    throw invalid("capacity");
  }
  let maxWeightKg: number | null = null;
  if (cap.maxWeightKg !== undefined && cap.maxWeightKg !== null) {
    if (!isWhole(cap.maxWeightKg, TRIP_LIMITS.minWeightKg, TRIP_LIMITS.maxWeightKg)) {
      throw invalid("maxWeightKg");
    }
    maxWeightKg = cap.maxWeightKg;
  }

  if (!isWhole(minServiceFeeQar, TRIP_LIMITS.minFeeQar, TRIP_LIMITS.maxFeeQar)) {
    throw invalid("minServiceFeeQar");
  }

  let notes: string | null = null;
  if (data.notes !== undefined && data.notes !== null) {
    if (typeof data.notes !== "string") throw invalid("notes");
    const trimmed = data.notes.trim();
    if (trimmed.length > TRIP_LIMITS.maxNotesLength) throw invalid("notes");
    if (hasContactOrLink(trimmed)) throw new HttpsError("invalid-argument", "contact-info");
    notes = trimmed.length === 0 ? null : trimmed;
  }

  return {
    placeId,
    category: category as TripCategory,
    departureAt,
    expectedReturnAt,
    startAreaId,
    deliveryMethods: cleanMethods,
    capacity: {
      maxRequests: cap.maxRequests,
      smallItemsOnly: cap.smallItemsOnly,
      noFragile: cap.noFragile,
      maxWeightKg,
    },
    minServiceFeeQar,
    notes,
  };
}

function parseTripId(data: unknown, allowedKeys: string[] = ["tripId"]): string {
  if (!isRecord(data)) throw invalid("input");
  for (const key of Object.keys(data)) {
    if (!allowedKeys.includes(key)) throw invalid(key);
  }
  if (typeof data.tripId !== "string" || !ID_PATTERN.test(data.tripId)) throw invalid("tripId");
  return data.tripId;
}

// ------------------------------------------------------------- helpers

/** The public summary copied onto trips (BLM-R-0010 keeps it fresh). */
export function travelerSummaryFrom(profile: Record<string, unknown>): DocumentData {
  return {
    displayName: profile.displayName ?? "",
    photoPath: profile.photoPath ?? null,
    ratingAvg: profile.ratingAvg ?? 0,
    ratingCount: profile.ratingCount ?? 0,
    verificationLevel: profile.verificationLevel ?? 0,
    isTrustedTraveler: profile.isTrustedTraveler === true,
  };
}

/** Destination fields from a place document (public place, never a person). */
async function destinationFor(placeId: string, category: TripCategory): Promise<DocumentData> {
  const place = await db().collection("places").doc(placeId).get();
  const data: Record<string, unknown> | undefined = place.data();
  if (!place.exists || !data) throw new HttpsError("not-found", "place-not-found");
  return {
    placeId,
    name: data.name,
    // Same as the top-level `category` (docs/data-model.md).
    category,
    areaId: data.areaId ?? null,
    areaName: data.areaName ?? null,
    point: data.point ?? null,
  };
}

function tripFields(input: TripInput, destination: DocumentData): DocumentData {
  return {
    destination,
    category: input.category,
    startArea: { id: input.startAreaId, name: AREA_NAMES[input.startAreaId] },
    departureAt: Timestamp.fromDate(input.departureAt),
    expectedReturnAt: Timestamp.fromDate(input.expectedReturnAt),
    deliveryMethods: input.deliveryMethods,
    capacity: input.capacity,
    minServiceFeeQar: input.minServiceFeeQar,
    notes: input.notes,
  };
}

/** Audit entry for a status change. No names, no notes (no personal data). */
function audit(
  tx: Transaction,
  tripId: string,
  from: TripStatus | null,
  to: TripStatus,
  actor: "owner" | "system" | "admin",
): void {
  tx.create(db().collection("audit_log").doc(), {
    type: "trip_status",
    tripId,
    from,
    to,
    actor,
    at: FieldValue.serverTimestamp(),
  });
}

function reportWords(tx: Transaction, tripId: string, uid: string, input: TripInput, words: string[]): void {
  if (words.length === 0) return;
  systemReport(tx, { targetType: "trip", targetId: tripId, reportedUid: uid, texts: [input.notes], words });
}

/**
 * Ends a trip that its traveler did not end: a suspension or an admin
 * (Phase 9). Writes only. `cancelledBy` makes the trigger close its requests
 * with the neutral reason; the real cause and the admin are in the logs.
 */
export function endTrip(tx: Transaction, trip: DocumentReference, from: TripStatus, by: "system" | "admin"): void {
  tx.update(trip, { status: "cancelled", cancelledBy: by, updatedAt: FieldValue.serverTimestamp() });
  audit(tx, trip.id, from, "cancelled", by);
}

/** The caller's verified phone, from Auth on the server (never the app). */
async function requirePhone(uid: string): Promise<void> {
  const user = await adminAuth().getUser(uid);
  if (!user.phoneNumber) throw new HttpsError("failed-precondition", "phone-required");
  await refuseRejoin(user);
}

// ------------------------------------------------------------ callables

/**
 * publishTrip: creates a published trip. Needs a profile that is not
 * suspended and a phone number on the Auth account (Phase 2 decision D3).
 * The open-trip cap and the profile are checked in the same transaction
 * that writes the trip.
 */
export async function publishTripHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ tripId: string }> {
  const uid = requireUid(request);
  const input = parseTripInput(request.data, now);
  await enforceRateLimit(uid, "publishTrip", now);
  await requirePhone(uid);
  const wordsToCheck = await checkWords([input.notes]);
  const destination = await destinationFor(input.placeId, input.category);

  const firestore = db();
  const tripRef = firestore.collection("trips").doc();
  const openQuery = firestore
    .collection("trips")
    .where("travelerId", "==", uid)
    .where("status", "in", [...OPEN_TRIP_STATUSES]);

  await firestore.runTransaction(async (tx) => {
    const [profile, open] = await Promise.all([readPerson(tx, uid), tx.get(openQuery)]);
    const data = requireActive(profile);
    if (open.size >= TRIP_LIMITS.maxOpenTrips) {
      throw new HttpsError("resource-exhausted", "open-trips-limit");
    }
    tx.create(tripRef, {
      travelerId: uid,
      travelerSummary: travelerSummaryFrom(data),
      ...tripFields(input, destination),
      acceptedRequests: 0,
      status: "published",
      isInternational: false,
      isSample: false,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    audit(tx, tripRef.id, null, "published", "owner");
    reportWords(tx, tripRef.id, uid, input, wordsToCheck);
  });
  logger.info("trip published", { tripId: tripRef.id });
  return { tripId: tripRef.id };
}

interface OwnedTrip {
  ref: DocumentReference;
  data: DocumentData;
  status: TripStatus;
}

/** Reads the trip and the caller's profile in the transaction. */
async function readOwnedTrip(tx: Transaction, uid: string, tripId: string): Promise<OwnedTrip> {
  const firestore = db();
  const ref = firestore.collection("trips").doc(tripId);
  const [trip, profile] = await Promise.all([
    tx.get(ref),
    readPerson(tx, uid),
  ]);
  requireActive(profile);
  const data = trip.data();
  // Someone else's trip looks the same as a missing one.
  if (!trip.exists || !data || data.travelerId !== uid) {
    throw new HttpsError("not-found", "trip-not-found");
  }
  return { ref, data, status: data.status as TripStatus };
}

/**
 * updateTrip: the owner edits a published trip while no request is
 * accepted (SPEC 8). The same checks as publish; status never changes here.
 */
export async function updateTripHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ tripId: string }> {
  const uid = requireUid(request);
  const tripId = parseTripId(isRecord(request.data) ? { tripId: request.data.tripId } : null);
  const input = parseTripInput(request.data, now, ["tripId"]);
  await enforceRateLimit(uid, "updateTrip", now);
  const wordsToCheck = await checkWords([input.notes]);
  const destination = await destinationFor(input.placeId, input.category);

  await db().runTransaction(async (tx) => {
    const trip = await readOwnedTrip(tx, uid, tripId);
    if (trip.status !== "published") throw new HttpsError("failed-precondition", "not-editable");
    // The job can run up to 15 minutes late: a trip whose departure passed
    // has started, even while it still says published (ADR 0007).
    const departure = toDate(trip.data.departureAt);
    if (!departure || departure.getTime() <= now.getTime()) {
      throw new HttpsError("failed-precondition", "not-editable");
    }
    if (Number(trip.data.acceptedRequests ?? 0) > 0) {
      throw new HttpsError("failed-precondition", "has-commitments");
    }
    tx.update(trip.ref, {
      ...tripFields(input, destination),
      updatedAt: FieldValue.serverTimestamp(),
    });
    // Only for new notes: an old, decided report stays closed.
    if (trip.data.notes !== input.notes) reportWords(tx, tripId, uid, input, wordsToCheck);
  });
  return { tripId };
}

/** cancelTrip: the owner cancels a published or active trip. */
export async function cancelTripHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: TripStatus }> {
  const uid = requireUid(request);
  const tripId = parseTripId(request.data);
  await enforceRateLimit(uid, "cancelTrip", now);
  await db().runTransaction(async (tx) => {
    const trip = await readOwnedTrip(tx, uid, tripId);
    if (!(OPEN_TRIP_STATUSES as readonly string[]).includes(trip.status)) {
      throw new HttpsError("failed-precondition", "not-cancellable");
    }
    // Phase 7 (D2): someone may have spent money on these orders.
    const bought = await tx.get(
      db()
        .collection("orders")
        .where("tripId", "==", tripId)
        .where("status", "in", [...AFTER_PURCHASE, "disputed"])
        .limit(1),
    );
    if (!bought.empty) throw new HttpsError("failed-precondition", "has-purchased-orders");
    tx.update(trip.ref, { status: "cancelled", updatedAt: FieldValue.serverTimestamp() });
    audit(tx, tripId, trip.status, "cancelled", "owner");
  });
  return { status: "cancelled" };
}

/**
 * completeTrip: the owner marks a trip as done once it has started
 * (active, or published with the departure time passed: the job can lag).
 */
export async function completeTripHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: TripStatus }> {
  const uid = requireUid(request);
  const tripId = parseTripId(request.data);
  await enforceRateLimit(uid, "completeTrip", now);
  await db().runTransaction(async (tx) => {
    const trip = await readOwnedTrip(tx, uid, tripId);
    const departure = toDate(trip.data.departureAt);
    const started =
      trip.status === "active" ||
      (trip.status === "published" && departure !== null && departure.getTime() <= now.getTime());
    if (!started) throw new HttpsError("failed-precondition", "not-completable");
    tx.update(trip.ref, { status: "completed", updatedAt: FieldValue.serverTimestamp() });
    audit(tx, tripId, trip.status, "completed", "owner");
  });
  return { status: "completed" };
}

// ------------------------------------------------------- scheduled job

export interface LifecycleResult {
  activated: number;
  expired: number;
  /** Guest copies removed by the safety net. */
  publicRemoved?: number;
}

/** What the job does to one trip now, or null for nothing. Pure. */
export function lifecycleMove(data: DocumentData, now: Date): TripStatus | null {
  const status = data.status as TripStatus;
  if (status !== "published" && status !== "active") return null;
  const departure = toDate(data.departureAt);
  const ret = toDate(data.expectedReturnAt);
  if (ret && ret.getTime() <= now.getTime()) return "expired";
  if (status === "published" && departure && departure.getTime() <= now.getTime()) {
    return "active";
  }
  return null;
}

/**
 * The scheduled trip job (every 15 minutes, Asia/Qatar): published trips
 * whose departure passed become active; open trips whose return time passed
 * become expired. Each trip moves in its own transaction that reads the
 * status again, so a cancel or completion at the same moment wins cleanly.
 * Safe to run twice (idempotent).
 */
export async function runTripLifecycle(
  now: Date = new Date(),
  pageSize = 200,
): Promise<LifecycleResult> {
  const firestore = db();
  const result: LifecycleResult = { activated: 0, expired: 0 };
  const nowTs = Timestamp.fromDate(now);
  const queries = [
    { status: "published", field: "departureAt" },
    { status: "active", field: "expectedReturnAt" },
  ];
  for (const { status, field } of queries) {
    // Each pass moves the trips it finds out of the query, so the next
    // page starts again from the top. A cap stops a runaway loop.
    for (let pass = 0; pass < 50; pass++) {
      const snap = await firestore
        .collection("trips")
        .where("status", "==", status)
        .where(field, "<=", nowTs)
        .orderBy(field)
        .limit(pageSize)
        .get();
      if (snap.empty) break;
      let moved = 0;
      for (const doc of snap.docs) {
        const to = await firestore.runTransaction(async (tx) => {
          const fresh = await tx.get(doc.ref);
          const data = fresh.data();
          if (!data) return null;
          const next = lifecycleMove(data, now);
          if (!next) return null;
          tx.update(doc.ref, { status: next, updatedAt: FieldValue.serverTimestamp() });
          audit(tx, doc.id, data.status as TripStatus, next, "system");
          return next;
        });
        if (to === "active") result.activated++;
        if (to === "expired") result.expired++;
        if (to) moved++;
      }
      if (snap.size < pageSize || moved === 0) break;
    }
  }
  // Safety net for the guest copy (best effort): a copy whose rounded-up
  // return time has passed is checked against its trip and removed if not
  // visible. A page where nothing is removed ends the loop; normally the
  // trip has expired first, so such pages do not happen.
  for (let pass = 0; pass < 50; pass++) {
    const stale = await firestore
      .collection("trips_public")
      .where("expectedReturnAt", "<", nowTs)
      .limit(pageSize)
      .get();
    if (stale.empty) break;
    let removed = 0;
    for (const doc of stale.docs) {
      if ((await syncPublicTrip(doc.id)) === "deleted") removed++;
    }
    result.publicRemoved = (result.publicRemoved ?? 0) + removed;
    if (stale.size < pageSize || removed === 0) break;
  }
  logger.info("trip lifecycle run", result);
  return result;
}

/**
 * Brings trips_public/{tripId} in step with the trip (decision D3). The
 * trip is read inside a transaction, so when two runs overlap the one that
 * commits last always used the latest trip: an old run cannot bring back a
 * cancelled or deleted trip.
 */
export async function syncPublicTrip(tripId: string): Promise<"written" | "deleted"> {
  const firestore = db();
  return firestore.runTransaction(async (tx) => {
    const latest = await tx.get(firestore.collection("trips").doc(tripId));
    const publicRef = firestore.collection("trips_public").doc(tripId);
    const copy = buildPublicTrip(latest.data());
    if (copy) {
      tx.set(publicRef, copy);
      return "written" as const;
    }
    tx.delete(publicRef);
    return "deleted" as const;
  });
}

// ------------------------------------------------- profile -> trips sync

const SUMMARY_FIELDS = ["displayName", "photoPath", "ratingAvg", "ratingCount", "verificationLevel", "isTrustedTraveler"];

/**
 * Keeps trips in step with their traveler's profile (BLM-R-0010):
 * - profile deleted: nothing (account deletion removes the trips itself,
 *   and this must never bring data back);
 * - name, photo, rating or level changed: the summary on open trips is
 *   refreshed.
 */
export async function syncTravelerTrips(
  uid: string,
  before: DocumentData | undefined,
  after: DocumentData | undefined,
): Promise<{ updated: number }> {
  const out = { updated: 0 };
  if (!before || !after || !SUMMARY_FIELDS.some((f) => before[f] !== after[f])) return out;
  const firestore = db();

  const open = await firestore
    .collection("trips")
    .where("travelerId", "==", uid)
    .where("status", "in", [...OPEN_TRIP_STATUSES])
    .get();
  for (const doc of open.docs) {
    // Count after the commit: Firestore can run the callback more than once.
    const done = await firestore.runTransaction(async (tx) => {
      const fresh = await tx.get(doc.ref);
      const data = fresh.data();
      const status: unknown = data?.status;
      if (typeof status !== "string" || !(OPEN_TRIP_STATUSES as readonly string[]).includes(status)) {
        return null;
      }
      // Read the profile now, not the event's copy: profile triggers can
      // arrive out of order, and an older name must not win.
      const profile = await tx.get(firestore.collection("users").doc(uid));
      if (!profile.exists) return null;
      tx.update(doc.ref, { travelerSummary: travelerSummaryFrom(profile.data()!) });
      return "updated" as const;
    });
    if (done === "updated") out.updated++;
  }
  return out;
}

// ------------------------------------------------- account deletion

/**
 * Removes a deleted user's trips (and their guest copies) and the other
 * users' favorites that point to the user, in pages (BLM-T-0041). The
 * requests on these trips were already cancelled and scrubbed by
 * deleteRequestData (Phase 5), so the trips can be deleted outright: no
 * name or photo of the deleted person stays behind.
 */
export async function deleteTravelerData(uid: string, pageSize = 300): Promise<void> {
  const firestore = db();
  for (let pass = 0; pass < 100; pass++) {
    const trips = await firestore.collection("trips").where("travelerId", "==", uid).limit(pageSize).get();
    if (trips.empty) break;
    const batch = firestore.batch();
    for (const doc of trips.docs) {
      batch.delete(doc.ref);
      batch.delete(firestore.collection("trips_public").doc(doc.id));
    }
    await batch.commit();
    if (trips.size < pageSize) break;
  }
  for (let pass = 0; pass < 100; pass++) {
    const favorites = await firestore
      .collection("favorites")
      .where("type", "==", "traveler")
      .where("targetId", "==", uid)
      .limit(pageSize)
      .get();
    if (favorites.empty) break;
    for (const doc of favorites.docs) {
      const owner: unknown = doc.get("uid");
      // One transaction per follower: the favorite goes, and the counter
      // goes down only if it exists, never below 0.
      await firestore.runTransaction(async (tx) => {
        const fav = await tx.get(doc.ref);
        if (!fav.exists) return;
        const counterRef =
          typeof owner === "string" ? firestore.collection("favorite_counts").doc(owner) : null;
        const counter = counterRef ? await tx.get(counterRef) : null;
        tx.delete(doc.ref);
        if (counterRef && counter?.exists) {
          tx.update(counterRef, { count: Math.max(0, Number(counter.get("count") ?? 0) - 1) });
        }
      });
    }
    if (favorites.size < pageSize) break;
  }
}
