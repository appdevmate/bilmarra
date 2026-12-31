/**
 * What a suspension does to a person's trips, requests and orders (Phase 9,
 * decision D4). Started by the trigger on account_status and finished by
 * the 15-minute job when a run stopped half way.
 *
 * Every transaction reads the status again, so lifting a suspension during
 * the clean-up stops it. Running it twice changes nothing.
 */
import { QueryDocumentSnapshot, Transaction } from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";

import { isSuspendedStatus, statusRef } from "./account_status";
import { OPEN_TRIP_STATUSES, TripStatus } from "./config";
import { errorCode } from "./errors";
import { db } from "./firebase";
import { isVisibleStatus } from "./public_trip";
import { isLive, liveRequestsOf, systemCancel } from "./requests";
import { endTrip } from "./trips";

export interface CleanupResult {
  requests: number;
  trips: number;
  finished: boolean;
}

/** Requests first: then other people see "closed", not a cancelled trip. */
export async function cleanUpSuspended(uid: string, now: Date = new Date()): Promise<CleanupResult> {
  const firestore = db();
  const result: CleanupResult = { requests: 0, trips: 0, finished: false };
  const still = async (tx: Transaction): Promise<boolean> => isSuspendedStatus(await tx.get(statusRef(uid)));

  for (const field of ["customerId", "travelerId"] as const) {
    for (const doc of await liveRequestsOf(uid, field)) {
      const done = await firestore.runTransaction(async (tx) => {
        const fresh = (await tx.get(doc.ref)).data();
        if (!(await still(tx)) || !fresh || !isLive(fresh.status)) return false;
        return systemCancel(tx, doc.ref, fresh, "suspension", { now });
      });
      if (done) result.requests++;
    }
  }
  const trips = await firestore
    .collection("trips")
    .where("travelerId", "==", uid)
    .where("status", "in", [...OPEN_TRIP_STATUSES])
    .get();
  for (const doc of trips.docs) {
    const done = await firestore.runTransaction(async (tx) => {
      const status: unknown = (await tx.get(doc.ref)).get("status");
      if (!(await still(tx)) || !isVisibleStatus(status)) return false;
      endTrip(tx, doc.ref, status as TripStatus, "system");
      return true;
    });
    if (done) result.trips++;
  }
  result.finished = await firestore.runTransaction(async (tx) => {
    if (!(await still(tx))) return false;
    tx.update(statusRef(uid), { cleanupDone: true });
    return true;
  });
  return result;
}

/** Part of the 15-minute job. One person who fails never stops the others. */
export async function runSuspensionCleanup(now: Date = new Date(), pageSize = 100): Promise<{ finished: number; failed: number }> {
  const result = { finished: 0, failed: 0 };
  let last: QueryDocumentSnapshot | null = null;
  for (;;) {
    let query = db().collection("account_status").where("cleanupDone", "==", false).limit(pageSize);
    if (last) query = query.startAfter(last);
    const page = await query.get();
    for (const doc of page.docs) {
      if (!isSuspendedStatus(doc)) continue;
      try {
        if ((await cleanUpSuspended(doc.id, now)).finished) result.finished++;
      } catch (error) {
        result.failed++;
        logger.error("suspension clean-up failed", { code: errorCode(error) });
      }
    }
    if (page.size < pageSize) break;
    last = page.docs[page.docs.length - 1];
  }
  return result;
}
