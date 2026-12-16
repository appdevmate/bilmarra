/**
 * Guest copy of a trip: trips_public/{tripId} (Phase 4, owner decision D3,
 * risk BLM-R-0011). Guests read only this collection. It has the card fields
 * of the trip, but:
 * - departure rounded DOWN and return rounded UP to the hour (so the
 *   "still open" filter `expectedReturnAt >= now` keeps every open trip);
 * - createdAt rounded down to the hour; no updatedAt;
 * - no notes.
 * Only the onTripWritten trigger (and the emulator seed) write it.
 */
import { DocumentData, Timestamp } from "firebase-admin/firestore";

import { VISIBLE_TRIP_STATUSES } from "./config";

const HOUR_MS = 60 * 60 * 1000;

/** Fields copied as they are. Anything not listed (notes, ...) stays out. */
const COPIED_FIELDS = [
  "travelerId",
  "travelerSummary",
  "destination",
  "category",
  "startArea",
  "deliveryMethods",
  "capacity",
  "minServiceFeeQar",
  "acceptedRequests",
  "status",
  "isInternational",
  "isSample",
] as const;

export function toDate(value: unknown): Date | null {
  if (value instanceof Timestamp) return value.toDate();
  if (value instanceof Date) return value;
  return null;
}

/** Start of the hour (UTC hours; Qatar has a whole-hour offset). */
export function floorHour(date: Date): Date {
  return new Date(Math.floor(date.getTime() / HOUR_MS) * HOUR_MS);
}

/** The next whole hour, or the same time when it is already whole. */
export function ceilHour(date: Date): Date {
  return new Date(Math.ceil(date.getTime() / HOUR_MS) * HOUR_MS);
}

export function isVisibleStatus(status: unknown): boolean {
  return typeof status === "string" && (VISIBLE_TRIP_STATUSES as readonly string[]).includes(status);
}

/**
 * The guest copy for a trip document, or null when the trip must not be
 * shown to guests (not published/active, or missing times).
 */
export function buildPublicTrip(trip: DocumentData | undefined): DocumentData | null {
  if (!trip || !isVisibleStatus(trip.status)) return null;
  const departureAt = toDate(trip.departureAt);
  const expectedReturnAt = toDate(trip.expectedReturnAt);
  if (!departureAt || !expectedReturnAt) return null;
  const createdAt = toDate(trip.createdAt) ?? departureAt;
  const copy: DocumentData = {};
  const source = trip as Record<string, unknown>;
  for (const field of COPIED_FIELDS) {
    if (source[field] !== undefined) copy[field] = source[field];
  }
  copy.departureAt = Timestamp.fromDate(floorHour(departureAt));
  copy.expectedReturnAt = Timestamp.fromDate(ceilHour(expectedReturnAt));
  copy.createdAt = Timestamp.fromDate(floorHour(createdAt));
  copy.timesRounded = true;
  return copy;
}
