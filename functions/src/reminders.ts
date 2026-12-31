/**
 * Phase 8 jobs and trip alerts (SPEC 18, 22-C; ADR 0012).
 *
 * runReminders runs every 15 minutes. Its queries do not move
 * documents away, so they page with a cursor; fixed ids make a second run
 * harmless, and one broken document is logged and skipped.
 */
import { DocumentData, FieldPath, FieldValue, Query, QueryDocumentSnapshot, Timestamp } from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";

import { isAvailable, readPerson } from "./account_status";
import { ALERT_LIMITS, OPEN_REQUEST_STATUSES, PUSH_LIMITS, REMINDERS } from "./config";
import { blockRef } from "./conversations";
import { errorCode } from "./errors";
import { db } from "./firebase";
import { notificationData, notificationRef, notifyOnce } from "./notify";
import { AFTER_PURCHASE, BEFORE_PURCHASE, OrderStatus } from "./order_moves";
import { isVisibleStatus, toDate } from "./public_trip";
import { prefsFrom } from "./push";

const HOUR_MS = 3600_000;
const DAY_MS = 24 * HOUR_MS;

/** Pages with a cursor; a failing document never stops the others. */
async function forEachDoc(
  base: Query,
  pageSize: number,
  what: string,
  work: (doc: QueryDocumentSnapshot) => Promise<number>,
): Promise<{ done: number; failed: number }> {
  const out = { done: 0, failed: 0 };
  let last: QueryDocumentSnapshot | null = null;
  for (;;) {
    let query = base.limit(pageSize);
    if (last) query = query.startAfter(last);
    const page = await query.get();
    for (const doc of page.docs) {
      try {
        out.done += await work(doc);
      } catch (error) {
        out.failed++;
        logger.error(`${what} failed`, { id: doc.id, code: errorCode(error) });
      }
    }
    if (page.size < pageSize) return out;
    last = page.docs[page.docs.length - 1];
  }
}

export interface ReminderResult {
  offers: number;
  orders: number;
  trips: number;
  failed: number;
}

/** Windows shorter than this get no reminder: it would come at once. */
const isShort = (from: unknown, to: Date): boolean => {
  const start = toDate(from);
  return start !== null && to.getTime() - start.getTime() < REMINDERS.minWindowHours * HOUR_MS;
};

export async function runReminders(now: Date = new Date(), pageSize = 200): Promise<ReminderResult> {
  const result: ReminderResult = { offers: 0, orders: 0, trips: 0, failed: 0 };
  const nowTs = Timestamp.fromDate(now);
  const soon = Timestamp.fromDate(new Date(now.getTime() + REMINDERS.beforeHours * HOUR_MS));

  for (const status of OPEN_REQUEST_STATUSES) {
    const r = await forEachDoc(
      db()
        .collection("trip_requests")
        .where("status", "==", status)
        .where("openOfferExpiresAt", ">", nowTs)
        .where("openOfferExpiresAt", "<=", soon)
        .orderBy("openOfferExpiresAt"),
      pageSize,
      "offer reminder",
      async (doc) => {
        const data = doc.data();
        const ends = toDate(data.openOfferExpiresAt);
        const offerId = String(data.openOfferId);
        if (!ends) return 0;
        const offer = await doc.ref.collection("offers").doc(offerId).get();
        if (isShort(offer.get("createdAt"), ends)) return 0;
        // The person who did not make the offer has to answer.
        const uid = String(data.openOfferBy === "customer" ? data.travelerId : data.customerId);
        const made = await notifyOnce({
          id: `remind_offer_${offerId}`,
          uid,
          type: "offer_reminder",
          params: { requestId: doc.id, deadlineAt: ends.getTime() },
        });
        return made ? 1 : 0;
      },
    );
    result.offers += r.done;
    result.failed += r.failed;
  }

  const orders = await forEachDoc(
    db().collection("orders").where("deadlineAt", ">", nowTs).where("deadlineAt", "<=", soon).orderBy("deadlineAt"),
    pageSize,
    "order reminder",
    async (doc) => {
      const data = doc.data();
      const status = data.status as OrderStatus;
      const ends = toDate(data.deadlineAt);
      // After the handover nobody has to act: the order completes by itself.
      if (!ends || !(BEFORE_PURCHASE.includes(status) || AFTER_PURCHASE.includes(status))) return 0;
      if (status === "quote_accepted" && isShort(data.createdAt, ends)) return 0;
      const people = [String(data.travelerId)];
      if (status === "ready_for_handover") people.push(String(data.customerId));
      let made = 0;
      for (const uid of people) {
        const added = await notifyOnce({
          id: `remind_order_${doc.id}_${ends.getTime()}_${uid === String(data.travelerId) ? "traveler" : "customer"}`,
          uid,
          type: "order_reminder",
          params: { requestId: doc.id, deadlineAt: ends.getTime() },
        });
        if (added) made++;
      }
      return made;
    },
  );
  result.orders = orders.done;
  result.failed += orders.failed;

  const trips = await forEachDoc(
    db()
      .collection("trips")
      .where("status", "==", "published")
      .where("departureAt", ">", nowTs)
      .where("departureAt", "<=", Timestamp.fromDate(new Date(now.getTime() + REMINDERS.tripBeforeHours * HOUR_MS)))
      .orderBy("departureAt"),
    pageSize,
    "trip reminder",
    async (doc) => {
      if (doc.get("isSample") === true) return 0;
      const leaves = toDate(doc.get("departureAt"))!.getTime();
      const running = await db()
        .collection("orders")
        .where("tripId", "==", doc.id)
        .where("status", "in", [...BEFORE_PURCHASE])
        .get();
      let made = 0;
      const traveler = { uid: String(doc.get("travelerId")), params: { tripId: doc.id } };
      const customers = running.docs.map((o) => ({ uid: String(o.get("customerId")), params: { requestId: o.id } }));
      for (const { uid, params } of [traveler, ...customers]) {
        const id = `trip_start_${doc.id}_${leaves}_${uid}`;
        if (await notifyOnce({ id, uid, type: "trip_starting", params })) made++;
      }
      return made;
    },
  );
  result.trips = trips.done;
  result.failed += trips.failed;
  logger.info("reminders run", result);
  return result;
}

/** Removes old list entries, phones not seen for long and old claims. */
export async function runNotificationCleanup(now: Date = new Date(), pageSize = 300): Promise<number> {
  const before = (days: number): Timestamp => Timestamp.fromDate(new Date(now.getTime() - days * DAY_MS));
  const targets = [
    db().collection("notifications").where("createdAt", "<", before(PUSH_LIMITS.listDays)),
    db().collection("push_devices").where("seenAt", "<", before(PUSH_LIMITS.phoneDays)),
    db().collection("push_claims").where("at", "<", before(PUSH_LIMITS.claimDays)),
  ];
  let removed = 0;
  for (const query of targets) {
    for (let pass = 0; pass < 100; pass++) {
      const page = await query.limit(pageSize).get();
      if (page.empty) break;
      const batch = db().batch();
      page.docs.forEach((d) => batch.delete(d.ref));
      await batch.commit();
      removed += page.size;
      if (page.size < pageSize) break;
    }
  }
  return removed;
}

// ------------------------------------------------------------ trip alerts

/**
 * user_private changed: copies the trip alert switch onto the person's
 * saved destinations, so an alert reads only people who want one.
 */
export async function syncAlertFlag(
  uid: string,
  before: DocumentData | undefined,
  after: DocumentData | undefined,
): Promise<number> {
  if (!after) return 0;
  if (prefsFrom(before?.notificationPrefs).tripAlerts === prefsFrom(after.notificationPrefs).tripAlerts) return 0;
  // At most 100 favorites per person.
  return db().runTransaction(async (tx) => {
    const [settings, saved] = await Promise.all([
      tx.get(db().collection("user_private").doc(uid)),
      tx.get(db().collection("favorites").where("uid", "==", uid).where("type", "==", "destination")),
    ]);
    if (!settings.exists) return 0;
    const alerts = prefsFrom(settings.get("notificationPrefs")).tripAlerts;
    for (const doc of saved.docs) tx.update(doc.ref, { alerts });
    return saved.size;
  });
}

const qatarDay = (now: Date): string => new Date(now.getTime() + 3 * HOUR_MS).toISOString().slice(0, 10);

/** A new trip: tells people who saved the place and switched alerts on. */
export async function sendTripAlerts(
  tripId: string,
  now: Date = new Date(),
  maxPeople: number = ALERT_LIMITS.peoplePerTrip,
): Promise<number> {
  const trip = (await db().collection("trips").doc(tripId).get()).data();
  if (!trip || !isVisibleStatus(trip.status) || trip.isSample === true || trip.isInternational === true) return 0;
  const travelerId = String(trip.travelerId);
  const placeId = String((trip.destination as DocumentData | undefined)?.placeId ?? "");
  if (placeId.length === 0) return 0;
  const saved = await db()
    .collection("favorites")
    .where("type", "==", "destination")
    .where("targetId", "==", placeId)
    .where("alerts", "==", true)
    .orderBy(FieldPath.documentId())
    .limit(maxPeople)
    .get();
  const people = saved.docs.map((d) => String(d.get("uid"))).filter((uid) => uid !== travelerId);
  const day = qatarDay(now);

  const one = async (uid: string): Promise<boolean> =>
    db().runTransaction(async (tx) => {
      const countRef = db().collection("alert_counts").doc(uid);
      const ref = notificationRef(`alert_${tripId}_${uid}`);
      const [entry, count, settings, profile, a, b] = await Promise.all([
        tx.get(ref),
        tx.get(countRef),
        tx.get(db().collection("user_private").doc(uid)),
        readPerson(tx, uid),
        tx.get(blockRef(uid, travelerId)),
        tx.get(blockRef(travelerId, uid)),
      ]);
      if (entry.exists || a.exists || b.exists) return false;
      if (!isAvailable(profile)) return false;
      if (!prefsFrom(settings.get("notificationPrefs")).tripAlerts) return false;
      const places = count.get("day") === day ? ((count.get("places") as string[] | undefined) ?? []) : [];
      if (places.includes(placeId) || places.length >= ALERT_LIMITS.perDay) return false;
      tx.set(countRef, { day, places: [...places, placeId], updatedAt: FieldValue.serverTimestamp() });
      tx.create(ref, notificationData({ uid, type: "trip_alert", params: { tripId } }));
      return true;
    });

  let sent = 0;
  for (let i = 0; i < people.length; i += 20) {
    const answers = await Promise.allSettled(people.slice(i, i + 20).map(one));
    for (const r of answers) {
      if (r.status === "rejected") logger.error("trip alert failed", { tripId, code: errorCode(r.reason) });
      else if (r.value) sent++;
    }
  }
  return sent;
}
