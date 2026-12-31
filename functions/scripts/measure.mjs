// Counts the Firestore reads and writes of the main screens and jobs, with
// 2,000 people, 2,000 open trips and 5,000 requests. LOCAL EMULATOR only.
//   npm --prefix functions run measure
// Results and what they mean: docs/performance.md. The app's queries are
// copied here by hand (lib/features/*/data): change both together.
import { randomUUID } from "node:crypto";

import { Firestore, GeoPoint, Timestamp } from "firebase-admin/firestore";

const project = process.env.GCLOUD_PROJECT ?? "";
if (!process.env.FIRESTORE_EMULATOR_HOST || !project.startsWith("demo-")) {
  console.error("Run this with: npm --prefix functions run measure");
  process.exit(1);
}

// ------------------------------------------------------------ the counter
const used = { reads: 0, writes: 0 };
const stream = Firestore.prototype.requestStream;
Firestore.prototype.requestStream = async function (method, ...rest) {
  const result = await stream.call(this, method, ...rest);
  let docs = 0;
  const emit = result.emit;
  result.emit = function (event, data, ...more) {
    if (event === "data") {
      if (method === "runQuery" && data.document) docs++;
      if (method === "batchGetDocuments" && (data.found || data.missing)) docs++;
      if (method === "runAggregationQuery" && data.result) {
        // One read for up to 1,000 counted entries.
        const n = Math.max(...Object.values(data.result.aggregateFields).map((v) => Number(v.integerValue ?? 0)));
        docs += Math.max(1, Math.ceil(n / 1000));
      }
    }
    // A query without results costs one read.
    if (event === "end") used.reads += method === "runQuery" ? Math.max(1, docs) : docs;
    return emit.call(this, event, data, ...more);
  };
  return result;
};
const request = Firestore.prototype.request;
Firestore.prototype.request = function (method, body, ...rest) {
  if (method === "commit" || method === "batchWrite") used.writes += body.writes?.length ?? 0;
  return request.call(this, method, body, ...rest);
};

const { adminOverviewHandler, adminListHandler, adminGetHandler } = await import("../lib/admin_read.js");
const { sendMessageHandler, markConversationReadHandler } = await import("../lib/chat.js");
const { db, adminAuth } = await import("../lib/firebase.js");
const { runOrderLifecycle } = await import("../lib/orders.js");
const { updateProfileHandler } = await import("../lib/profile.js");
const { pushChatMessage, pushNotification } = await import("../lib/push.js");
const { runNotificationCleanup, runReminders, sendTripAlerts } = await import("../lib/reminders.js");
const { acceptOfferHandler, createRequestHandler, runRequestLifecycle, syncTripRequests, syncUserRequests } = await import("../lib/requests.js");
const { runRetention } = await import("../lib/retention.js");
const { runReviewPublishing, syncReviewSummaries } = await import("../lib/reviews.js");
const { runSafetySignals } = await import("../lib/signals.js");
const { runSuspensionCleanup } = await import("../lib/suspension.js");
const { publishTripHandler, runTripLifecycle, syncPublicTrip, syncTravelerTrips } = await import("../lib/trips.js");
const { runDailyTrust, trustOnProfileChange } = await import("../lib/trust.js");

// ------------------------------------------------------------ the data
const HOUR = 3600_000;
const now = new Date();
const t = (hours) => Timestamp.fromMillis(now.getTime() + hours * HOUR);
/** The same "random" numbers in every run. */
let seed = 7;
const rnd = (n) => (seed = (seed * 48271) % 2147483647) % n;
const PLACES = Array.from({ length: 40 }, (_, i) => `place${i}`);
const CATEGORIES = ["malls", "supermarkets", "pharmacies", "restaurants", "bakeries", "bookstores"];
const AREAS = ["doha", "al_rayyan", "al_wakrah", "lusail", "al_khor"];
const [USERS, TRIPS, REQUESTS] = [2000, 2000, 5000];
const uid = (i) => `u${i}`;

const writer = db().bulkWriter();
const put = (path, data) => void writer.set(db().doc(path), data);
const person = (i) => ({
  displayName: `Person ${i}`, photoPath: null, city: "doha", bio: null, isSample: false,
  verificationLevel: i % 3 === 0 ? 0 : 1, ratingAvg: 3 + (i % 21) / 10, ratingCount: i % 4 === 0 ? 0 : i % 30,
  completedOrders: i % 12, isTrustedTraveler: false,
});
const travelerSummary = (i) => ({ ...person(i), bio: undefined, city: undefined, isSample: undefined, completedOrders: undefined });
const clean = (o) => Object.fromEntries(Object.entries(o).filter(([, v]) => v !== undefined));
for (let i = 0; i < USERS; i++) {
  put(`users/${uid(i)}`, { ...person(i), createdAt: t(-24 * rnd(200)), updatedAt: t(0) });
  put(`user_private/${uid(i)}`, { preferredLanguage: "ar" });
}
for (const [i, p] of PLACES.entries()) {
  put(`places/${p}`, {
    name: { ar: `مكان ${i}`, en: `Place ${i}` }, category: CATEGORIES[i % 6], areaId: AREAS[i % 5],
    areaName: { ar: "الدوحة", en: "Doha" }, point: new GeoPoint(25.2, 51.4), isSample: false,
  });
}
for (let i = 0; i < TRIPS; i++) {
  const leaves = 1 + rnd(240);
  const place = rnd(40);
  put(`trips/t${i}`, {
    travelerId: uid(i % 800), travelerSummary: clean(travelerSummary(i % 800)), status: "published", isSample: false,
    destination: { placeId: PLACES[place], name: { ar: "م", en: "P" } }, category: CATEGORIES[place % 6],
    startArea: { id: AREAS[rnd(5)], name: { ar: "د", en: "D" } }, departureAt: t(leaves), expectedReturnAt: t(leaves + 1 + rnd(5)),
    minServiceFeeQar: 5 + rnd(60), acceptedRequests: rnd(3), capacity: { maxRequests: 3 }, notes: null, createdAt: t(-rnd(300)), updatedAt: t(0),
  });
}
for (let i = 0; i < REQUESTS; i++) {
  const [customerId, travelerId] = [uid(800 + rnd(1200)), uid(rnd(800))];
  const base = { tripId: `t${rnd(TRIPS)}`, customerId, travelerId, participantIds: [customerId, travelerId], isSample: false };
  const kind = i % 20; // 1 of 20 waits for an answer, 1 of 20 is a running order
  const ended = -1 - rnd(24 * 150);
  put(`trip_requests/r${i}`, {
    ...base, item: { name: "Coffee" }, createdAt: t(ended - 50), updatedAt: t(ended),
    status: kind === 0 ? "submitted" : kind === 1 ? "quote_accepted" : i % 3 === 0 ? "cancelled" : "quote_accepted",
    orderStatus: kind === 0 ? null : kind === 1 ? "traveler_accepted" : i % 3 === 0 ? "cancelled" : "completed",
    openOfferId: kind === 0 ? "o" : null, openOfferBy: "customer", openOfferExpiresAt: kind === 0 ? t(3 + rnd(40)) : null,
    endedAt: kind < 2 ? null : t(ended), detailsKept: true,
  });
  if (kind === 0) continue;
  put(`orders/r${i}`, {
    ...base, status: kind === 1 ? "traveler_accepted" : i % 3 === 0 ? "cancelled" : "completed", version: 3,
    closeReason: i % 3 === 0 ? "by_customer" : null, closedAt: kind === 1 ? null : t(ended),
    deadlineAt: kind === 1 ? t(3 + rnd(90)) : null, dispute: null, createdAt: t(ended - 40),
  });
}
for (let i = 0; i < 6000; i++) put(`notifications/n${i}`, { uid: uid(i % 300), type: "new_offer", params: {}, readAt: null, createdAt: t(-rnd(700)) });
await writer.close();

// Two people with real accounts, a trip, an order and a long chat.
const call = (who, data, admin = false) => ({
  data, auth: { uid: who, token: { auth_time: Math.floor(Date.now() / 1000), ...(admin ? { admin: true } : {}) } },
});
for (const [i, who] of ["trav", "cust"].entries()) {
  await adminAuth().deleteUser(who).catch(() => undefined);
  await adminAuth().createUser({ uid: who, email: `${who}@example.com`, emailVerified: true, phoneNumber: `+9745551000${i}` });
  await db().doc(`users/${who}`).set({ ...person(1), displayName: who, createdAt: t(-2000) });
  await db().doc(`user_private/${who}`).set({ preferredLanguage: "en" });
}
await adminAuth().createUser({ uid: "boss", email: "boss@example.com", emailVerified: true }).catch(() => undefined);
await adminAuth().setCustomUserClaims("boss", { admin: true });
const tripData = {
  placeId: PLACES[0], category: CATEGORIES[0], departureAt: now.getTime() + 5 * HOUR, expectedReturnAt: now.getTime() + 30 * HOUR,
  startAreaId: "doha", deliveryMethods: ["meetPublic"],
  capacity: { maxRequests: 5, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 }, minServiceFeeQar: 10, notes: null,
};
const itemData = (tripId) => ({
  tripId, itemName: "Coffee", description: null, quantity: 1, estimatedPriceQar: 40, maxBudgetQar: 50, suggestedFeeQar: 15,
  productUrl: null, brand: null, altAllowed: true, deliveryMethod: "meetPublic", instructions: null, allowedItemConfirmed: true,
});

// ------------------------------------------------------------ measuring
const rows = [];
async function measure(group, name, work, note = "") {
  Object.assign(used, { reads: 0, writes: 0 });
  const start = performance.now();
  const answer = await work();
  rows.push({ group, name, reads: used.reads, writes: used.writes, ms: Math.round(performance.now() - start), note: typeof answer === "string" ? answer : note });
  return answer;
}
const c = (name) => db().collection(name);
const OPEN = ["published", "active"];
const visible = () => c("trips").where("status", "in", OPEN).where("expectedReturnAt", ">=", Timestamp.fromDate(now));
const page = (q, after) => (after ? q.startAfter(after) : q).limit(20).get();
/** `extra`: reads by the security rules (one parent document per query). */
const screens = async (...queries) => void (await Promise.all(queries.map((q) => q.get())));

/** Like trip_search_controller.dart: at most 3 pages until 20 trips fit. */
async function search(query, fits) {
  let [last, found, read] = [null, 0, 0];
  for (let i = 0; i < 3 && found < 20; i++) {
    const got = await page(query.orderBy("expectedReturnAt"), last);
    read += got.size;
    found += got.docs.filter((d) => fits(d.data())).length;
    last = got.docs.at(-1);
    if (got.size < 20 || !fits.device) break;
  }
  const total = (await searchAll(query)).filter((d) => fits(d.data())).length;
  used.reads = read;
  return `${found} shown at once, ${total} exist`;
}
const searchAll = async (query) => (await query.get()).docs;
const device = (f) => Object.assign(f, { device: true });
const evening = (d) => [14, 15, 16, 17].includes(d.departureAt.toDate().getUTCHours());
const today = (d) => d.departureAt.toMillis() < now.getTime() + 24 * HOUR;

await measure("App", "Start: own profile, settings, badge", () =>
  screens(c("users").where("__name__", "==", "trav"), c("user_private").where("__name__", "==", "trav"), c("app_settings"),
    c("chat_state").where("__name__", "==", "trav"), c("notifications").where("uid", "==", "u1").orderBy("createdAt", "desc").limit(30)));
await measure("App", "Places list (once per start)", () => screens(c("places").limit(100)));
await measure("App", "Home", () =>
  screens(visible().orderBy("expectedReturnAt").limit(20), c("trips").where("status", "in", OPEN).orderBy("createdAt", "desc").limit(20),
    visible().where("startArea.id", "==", "doha").orderBy("expectedReturnAt").limit(20)));
await measure("App", "Search: no filter", () => search(visible(), () => true));
await measure("App", "Search: one category", () => search(visible().where("category", "==", "malls"), () => true));
await measure("App", "Search: one place", () => search(visible().where("destination.placeId", "in", [PLACES[3]]), () => true));
await measure("App", "Search: verified, rating 4.5 or more", () =>
  search(visible(), device((d) => d.travelerSummary.verificationLevel > 0 && d.travelerSummary.ratingCount > 0 && d.travelerSummary.ratingAvg >= 4.5)));
await measure("App", "Search: today", () => search(visible(), device(today)));
await measure("App", "Search: tomorrow or later in the evening, fee up to 15", () =>
  search(visible(), device((d) => !today(d) && evening(d) && d.minServiceFeeQar <= 15)));
const nextDay = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1);
await measure("App", "Search: tomorrow", () =>
  search(c("trips").where("status", "in", OPEN).where("expectedReturnAt", ">=", Timestamp.fromDate(nextDay)),
    device((d) => d.departureAt.toDate().getTime() >= nextDay.getTime() && d.departureAt.toMillis() < nextDay.getTime() + 24 * HOUR)));
await measure("App", "Search: malls from one area", () =>
  search(visible().where("category", "==", "malls").where("startArea.id", "==", "al_khor"), () => true));
await measure("App", "Search: sorted by fee or nearest (reads 100)", async () => {
  let last = null;
  for (let i = 0; i < 5; i++) last = (await page(visible().orderBy("expectedReturnAt"), last)).docs.at(-1);
});
await measure("App", "Trip page: trip, traveler's other trips, 3 reviews", () =>
  screens(c("reviews").where("toUid", "==", "u1").where("toRole", "==", "traveler").where("state", "==", "published").orderBy("publishedAt", "desc").limit(3),
    c("trips").where("__name__", "==", "t1"), visible().where("travelerId", "==", "u1").orderBy("expectedReturnAt").limit(20)));
await measure("App", "Orders tab: one list", () => screens(c("trip_requests").where("travelerId", "==", "u1").orderBy("updatedAt", "desc").limit(20)));

const { tripId } = await measure("Action", "Publish a trip", () => publishTripHandler(call("trav", tripData), now));
await measure("Action", "  its triggers", async () => { await syncPublicTrip(tripId); await syncTripRequests(tripId); await sendTripAlerts(tripId, now); });
await measure("Action", "  for each person with an alert for the place", async () => {
  await db().doc("user_private/u900").set({ notificationPrefs: { tripAlerts: true } }, { merge: true });
  await db().doc("favorites/u900_p").set({ uid: "u900", type: "destination", targetId: PLACES[0], alerts: true });
  used.reads = used.writes = 0;
  await sendTripAlerts(tripId, now);
  await pushNotification(`alert_${tripId}_u900`);
  used.reads -= 2; // the trip, and the query that finds nobody
});
const { requestId } = await measure("Action", "Send a request", () => createRequestHandler(call("cust", itemData(tripId)), now));
const offerId = (await db().doc(`trip_requests/${requestId}`).get()).get("openOfferId");
await measure("Action", "Accept an offer", () => acceptOfferHandler(call("trav", { requestId, offerId, feeQar: 15 }), now));
const say = (i) => sendMessageHandler(call("cust", { requestId, clientMessageId: randomUUID(), kind: "text", text: `Message ${i}` }), now);
await measure("Action", "Send a message", () => say(0));
const sent = (await db().collection(`conversations/${requestId}/messages`).limit(1).get()).docs[0];
await measure("Action", "  its push", () => pushChatMessage(requestId, sent.id, sent.data()));
const entry = (await c("notifications").where("uid", "==", "trav").limit(1).get()).docs[0];
await measure("Action", "Push of one new entry in the notification list", () => pushNotification(entry.id));
const more = db().bulkWriter();
for (let i = 0; i < 300; i++) void more.set(db().doc(`conversations/${requestId}/messages/m${i}`), { senderId: "cust", kind: "text", text: "Hi", createdAt: t(-i) });
await more.close();
await measure("App", "Open a chat with 300 messages", () =>
  screens(c("trip_requests").where("__name__", "==", requestId), c("conversations").where("__name__", "==", requestId),
    db().collection(`conversations/${requestId}/messages`).orderBy("createdAt", "desc").limit(30), db().collection(`conversations/${requestId}/shared_phones`)));
await measure("Action", "Mark a chat as read", () => markConversationReadHandler(call("trav", { requestId }), now));

const before = (await db().doc("users/u1").get()).data();
await db().doc("user_private/u1").set({ preferredLanguage: "en" });
await measure("Action", "Change the name", () => updateProfileHandler(call("u1", { displayName: "New name", city: "doha", bio: null }), now));
const after = (await db().doc("users/u1").get()).data();
const live = (await c("trip_requests").where("travelerId", "==", "u1").where("openOfferBy", "==", "customer").get()).docs
  .filter((d) => ["submitted", "quote_accepted"].includes(d.get("status")) && !["completed", "cancelled"].includes(d.get("orderStatus"))).length;
await measure("Action", "  its triggers", async () => {
  await syncTravelerTrips("u1", before, after);
  await syncUserRequests("u1", before, after);
  await syncReviewSummaries("u1", before, after);
  await trustOnProfileChange("u1", before, after);
  return `3 open trips, ${live} running requests`;
});

await measure("Every 15 min", "Trips", () => runTripLifecycle(now));
await measure("Every 15 min", "Requests", () => runRequestLifecycle(now));
await measure("Every 15 min", "Orders", () => runOrderLifecycle(now));
await measure("Every 15 min", "Suspensions", () => runSuspensionCleanup(now));
await runReminders(now);
await measure("Every 15 min", "Reminders (already sent)", () => runReminders(now));
await measure("Every 15 min", "Reviews", () => runReviewPublishing(now));
await measure("Every 15 min", "Old notifications", () => runNotificationCleanup(now));
await measure("Every day", "Trusted traveler badge", () => runDailyTrust(now));
await measure("Every day", "To check", () => runSafetySignals(now));
await measure("Every day", "Old data (nothing due)", () => runRetention(now));
await measure("Dashboard", "Overview, 30 days", () => adminOverviewHandler(call("boss", { days: 30 }, true), now));
await measure("Dashboard", "One list page", () => adminListHandler(call("boss", { kind: "requests" }, true), now));
await measure("Dashboard", "A person", () => adminGetHandler(call("boss", { kind: "user", id: "u1" }, true), now));

for (const r of rows) {
  console.log(`| ${r.group} | ${r.name} | ${r.reads} | ${r.writes} | ${r.note} |  <!-- ${r.ms} ms on this machine -->`);
}
process.exit(0);
