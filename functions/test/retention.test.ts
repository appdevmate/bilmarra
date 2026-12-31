/* eslint-disable @typescript-eslint/no-unsafe-member-access,
   @typescript-eslint/no-unsafe-assignment -- Firestore test data is untyped. */
/**
 * Phase 10, decision D1: how long data is kept. Firestore, Auth and Storage
 * emulators. Requests are made with the real callables, so the fields the
 * job looks for are the ones the app really writes.
 */
import { randomUUID } from "node:crypto";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

import { DocumentData, GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { beforeEach, describe, expect, it, vi } from "vitest";

import { clearAdminNotes } from "../src/admin_actions";
import { sendMessageHandler } from "../src/chat";
import { adminAuth, bucket, db } from "../src/firebase";
import { orderRef, prepareMove, writeMove } from "../src/order_writes";
import { advanceOrderHandler, cancelOrderHandler, openDisputeHandler } from "../src/orders";
import { acceptOfferHandler, cancelRequestHandler, createRequestHandler, makeOfferHandler, syncTripRequests } from "../src/requests";
import { monthsBefore, runRetention } from "../src/retention";
import { publishTripHandler } from "../src/trips";

const HOUR = 3600_000;
const DAY = 24 * HOUR;
const NOW = new Date("2027-01-10T09:00:00Z");
const at = (hours: number): Date => new Date(NOW.getTime() + hours * HOUR);
const ts = (d: Date): Timestamp => Timestamp.fromDate(d);
/** The first moment something from `from` is due, and one day before it. */
const after = (from: Date, months: number, days = 0): Date => {
  const d = new Date(from);
  d.setUTCMonth(d.getUTCMonth() + months);
  return new Date(d.getTime() + days * DAY);
};

const call = (uid: string, data: unknown): CallableRequest<unknown> =>
  ({ data, auth: { uid, token: { auth_time: Math.floor(NOW.getTime() / 1000) } } }) as unknown as CallableRequest<unknown>;
const get = async (path: string): Promise<any> => (await db().doc(path).get()).data(); // eslint-disable-line @typescript-eslint/no-explicit-any
const size = async (path: string): Promise<number> => (await db().collection(path).get()).size;
const exists = async (path: string): Promise<boolean> => (await bucket().file(path).exists())[0];
const file = (path: string): Promise<void> => bucket().file(path).save(Buffer.from("x"), { contentType: "image/jpeg" });

/** Everything in the database, to prove that nothing else changed. */
async function dump(skip: RegExp): Promise<Record<string, DocumentData>> {
  const out: Record<string, DocumentData> = {};
  const walk = async (collections: FirebaseFirestore.CollectionReference[]): Promise<void> => {
    for (const c of collections) {
      for (const ref of await c.listDocuments()) {
        const data = (await ref.get()).data();
        if (data && !skip.test(ref.path)) out[ref.path] = data;
        await walk(await ref.listCollections());
      }
    }
  };
  await walk(await db().listCollections());
  return out;
}

beforeEach(async () => {
  await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-bilmarra/databases/(default)/documents`,
    { method: "DELETE" },
  );
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
  await bucket().deleteFiles({ force: true });
  for (const [uid, phoneNumber] of Object.entries({ trav: "+97455500001", cust: "+97455500002" })) {
    await adminAuth().createUser({ uid, email: `${uid}@example.com`, emailVerified: true, phoneNumber });
    await db().doc(`users/${uid}`).set({
      displayName: `Name ${uid}`, photoPath: null, city: "doha", bio: null, verificationLevel: 1,
      ratingAvg: 4.5, ratingCount: 2, completedOrders: 3, isTrustedTraveler: true, createdAt: ts(at(-1440)),
    });
    await db().doc(`user_private/${uid}`).set({ preferredLanguage: "en" });
  }
  await db().doc("places/villaggio").set({
    name: { ar: "فيلاجيو", en: "Villaggio Mall" }, category: "malls", areaId: "al_rayyan",
    areaName: { ar: "الريان", en: "Al Rayyan" }, point: new GeoPoint(25.26, 51.44),
  });
});

const publish = async (): Promise<string> =>
  (
    await publishTripHandler(
      call("trav", {
        placeId: "villaggio", category: "malls", departureAt: at(2).getTime(), expectedReturnAt: at(30).getTime(),
        startAreaId: "doha", deliveryMethods: ["meetPublic"],
        capacity: { maxRequests: 3, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 }, minServiceFeeQar: 10, notes: null,
      }),
      NOW,
    )
  ).tripId;
const ask = async (tripId: string): Promise<string> =>
  (
    await createRequestHandler(
      call("cust", {
        tripId, itemName: "Perfume", description: "The blue one", quantity: 1, estimatedPriceQar: 40, maxBudgetQar: 50,
        suggestedFeeQar: 15, productUrl: "https://shop.example/p", brand: "Oud", altAllowed: true, deliveryMethod: "meetPublic",
        instructions: "Ask for a gift bag", allowedItemConfirmed: true,
      }),
      NOW,
    )
  ).requestId;
const say = (id: string, text: string): Promise<unknown> =>
  sendMessageHandler(call("cust", { requestId: id, clientMessageId: randomUUID(), kind: "text", text }), NOW);

/** A request with a note, a chat, photos and an order that was cancelled. */
async function endedOrder(): Promise<{ id: string; tripId: string; ended: Date }> {
  const tripId = await publish();
  const id = await ask(tripId);
  await makeOfferHandler(
    call("trav", { requestId: id, feeQar: 20, note: "It is far", replacesOfferId: (await get(`trip_requests/${id}`)).openOfferId }),
    NOW,
  );
  await acceptOfferHandler(call("cust", { requestId: id, offerId: (await get(`trip_requests/${id}`)).openOfferId, feeQar: 20 }), NOW);
  await say(id, "See you there");
  await file(`request_photos/${id}.jpg`);
  await file(`chat_photos/${id}/a.jpg`);
  await cancelOrderHandler(call("cust", { orderId: id, fromStatus: (await get(`orders/${id}`)).status, reason: "changed_plans" }), at(3));
  await db().doc(`trips/${tripId}`).update({ status: "completed" });
  const ended = ((await get(`trip_requests/${id}`)).endedAt as Timestamp).toDate();
  return { id, tripId, ended };
}

const DETAILS = ["description", "brand", "url", "imagePath"] as const;

describe("6 months: chats and item details", () => {
  it("counts calendar months", () => {
    const day = (s: string, m: number): string => monthsBefore(new Date(s), m).toISOString().slice(0, 10);
    expect(day("2027-07-01T04:30:00Z", 6)).toBe("2027-01-01");
    expect(day("2027-08-31T04:30:00Z", 6)).toBe("2027-02-28");
    expect(day("2028-02-29T04:30:00Z", 24)).toBe("2026-02-28");
    expect(day("2027-03-31T04:30:00Z", 12)).toBe("2026-03-31");
  });

  it("nothing goes one day before, everything goes one day after", async () => {
    const { id, ended } = await endedOrder();
    expect(ended.getTime()).toBe(at(3).getTime());
    await runRetention(after(ended, 6, -1));
    expect(await size(`conversations/${id}/messages`)).toBe(1);
    expect((await get(`trip_requests/${id}`)).item.description).toBe("The blue one");
    expect(await exists(`chat_photos/${id}/a.jpg`)).toBe(true);
    expect((await get("chat_state/trav")).unreadTotal).toBe(1);

    const before = await get(`trip_requests/${id}`);
    const result = await runRetention(after(ended, 6, 1));
    expect(result.request_details).toEqual({ done: 1, held: 0, failed: 0 });
    const request = await get(`trip_requests/${id}`);
    for (const key of DETAILS) expect(request.item[key]).toBeNull();
    expect(request.instructions).toBeNull();
    expect(request.item.name).toBe("Perfume");
    expect(request.updatedAt).toEqual(before.updatedAt);
    expect([request.status, request.orderStatus, request.agreedFeeQar]).toEqual(["cancelled", "cancelled", 20]);
    const offers = await db().collection(`trip_requests/${id}/offers`).get();
    expect(offers.docs.map((o) => o.get("note") as unknown)).toEqual([null, null]);
    expect(offers.docs.map((o) => Number(o.get("feeQar"))).sort()).toEqual([15, 20]);
    expect(await size(`conversations/${id}/messages`)).toBe(0);
    expect(await get(`conversations/${id}`)).toMatchObject({ lastMessage: null, messagesRemoved: true });
    expect(await exists(`chat_photos/${id}/a.jpg`)).toBe(false);
    expect(await exists(`request_photos/${id}.jpg`)).toBe(false);
    expect(await get("chat_state/trav")).toMatchObject({ unreadTotal: 0, unreadBy: {} });
    expect(await get(`orders/${id}`)).toBeDefined();
    // Done once: the next run finds nothing.
    expect((await runRetention(after(ended, 6, 2))).request_details).toEqual({ done: 0, held: 0, failed: 0 });
  });

  it("a request without an order uses the time it closed", async () => {
    const id = await ask(await publish());
    await cancelRequestHandler(call("cust", { requestId: id }), NOW);
    const request = await get(`trip_requests/${id}`);
    expect(request.endedAt).toEqual(request.closedAt);
    await runRetention(after((request.endedAt as Timestamp).toDate(), 6, 1));
    expect((await get(`trip_requests/${id}`)).item.description).toBeNull();
  });

  it("a completed order uses the time the order ended", async () => {
    const tripId = await publish();
    const id = await ask(tripId);
    await acceptOfferHandler(call("trav", { requestId: id, offerId: (await get(`trip_requests/${id}`)).openOfferId, feeQar: 15 }), NOW);
    expect((await get(`trip_requests/${id}`)).endedAt).toBeNull();
    await db().doc(`orders/${id}`).update({ status: "customer_confirmed" });
    await db().runTransaction(async (tx) => {
      const order = (await tx.get(orderRef(id))).data()!;
      writeMove(tx, id, await prepareMove(tx, id, order, { to: "completed", byRole: "system", actorUid: null, now: at(9) }));
    });
    expect((await get(`trip_requests/${id}`)).endedAt).toEqual(ts(at(9)));
    expect((await get(`orders/${id}`)).closedAt).toEqual(ts(at(9)));
  });
});

describe("what waits", () => {
  it.each([
    ["a report about the chat", (id: string) => ({ targetType: "conversation", targetId: id })],
    ["a report about a review of it", (id: string) => ({ targetType: "review", targetId: `${id}_customer` })],
  ])("%s holds the request until it is decided", async (_name, target) => {
    const { id, ended } = await endedOrder();
    await db().doc("reports/r1").set({ ...target(id), status: "open", createdAt: ts(NOW), reportedUid: "cust" });
    const late = after(ended, 30);
    const result = await runRetention(late);
    expect(result.request_details).toEqual({ done: 0, held: 1, failed: 0 });
    expect(result.requests).toEqual({ done: 0, held: 1, failed: 0 });
    expect(result.trips.held).toBe(1);
    expect(await size(`conversations/${id}/messages`)).toBe(1);
    await db().doc("reports/r1").update({ status: "dismissed", decidedAt: ts(late) });
    await runRetention(late);
    expect(await get(`trip_requests/${id}`)).toBeUndefined();
    expect(await get("reports/r1")).toBeDefined();
  });

  it("an open problem holds the request", async () => {
    const { id, ended } = await endedOrder();
    await db().doc(`disputes/${id}_9`).set({ orderId: id, status: "open", createdAt: ts(NOW) });
    await runRetention(after(ended, 30));
    expect(await size(`conversations/${id}/messages`)).toBe(1);
    expect(await get(`disputes/${id}_9`)).toBeDefined();
  });

  it("a report about the trip holds the trip, not other people's chats", async () => {
    const { id, tripId, ended } = await endedOrder();
    await db().doc("reports/r1").set({ targetType: "trip", targetId: tripId, status: "open", createdAt: ts(NOW) });
    await runRetention(after(ended, 30));
    expect(await get(`trips/${tripId}`)).toBeDefined();
    expect(await get(`trip_requests/${id}`)).toBeUndefined();
  });

  it("a running order never goes, however old it is", async () => {
    const tripId = await publish();
    const id = await ask(tripId);
    await acceptOfferHandler(call("trav", { requestId: id, offerId: (await get(`trip_requests/${id}`)).openOfferId, feeQar: 15 }), NOW);
    await advanceOrderHandler(call("trav", { orderId: id, fromStatus: "traveler_accepted", toStatus: "item_purchased" }), at(3));
    await openDisputeHandler(call("cust", { orderId: id, fromStatus: "item_purchased", reason: "wrong_item", note: "tea" }), at(4));
    await say(id, "Where is it?");
    await runRetention(after(NOW, 60));
    expect((await get(`trip_requests/${id}`)).item.description).toBe("The blue one");
    expect(await size(`conversations/${id}/messages`)).toBe(1);
    expect(await get(`orders/${id}`)).toBeDefined();
    expect(await get(`trips/${tripId}`)).toBeDefined();
  });
});

describe("24 months: the request, the order and the trip", () => {
  it("go one day after the limit, with everything under them, and change nothing else", async () => {
    const { id, tripId, ended } = await endedOrder();
    await db().doc(`reviews/${id}_customer`).set({ orderId: id, fromUid: "cust", toUid: "trav", state: "published" });
    await file(`evidence/orders/${id}/a.jpg`);
    // 24 months after the order ended the trip has some hours left.
    await runRetention(after(ended, 24, -1));
    expect(await get(`trip_requests/${id}`)).toBeDefined();
    expect(await get(`orders/${id}`)).toBeDefined();

    const gone = new RegExp(`^(trip_requests|orders|conversations)/${id}|^trips/|^trips_public/|^audit_log/|^rate_limits/|^referrals/`);
    const before = await dump(gone);
    await runRetention(after(at(30), 24, 1));
    await syncTripRequests(tripId); // the trigger of the deleted trip
    for (const path of [`trip_requests/${id}`, `orders/${id}`, `conversations/${id}`, `trips/${tripId}`]) {
      expect(await get(path), path).toBeUndefined();
    }
    for (const path of [`trip_requests/${id}/offers`, `orders/${id}/events`, `conversations/${id}/messages`]) {
      expect(await size(path), path).toBe(0);
    }
    expect(await exists(`evidence/orders/${id}/a.jpg`)).toBe(false);
    // Profiles, ratings, badge, reviews, notifications: exactly as before.
    expect(await dump(gone)).toEqual(before);
    expect(Object.keys(before)).toContain("users/trav");
    expect(Object.keys(before)).toContain(`reviews/${id}_customer`);
  });

  it("a trip without requests stays until one day before 24 months, and goes one day after", async () => {
    const tripId = await publish();
    await db().doc(`trips/${tripId}`).update({ status: "expired" });
    await runRetention(after(at(30), 24, -1));
    expect(await get(`trips/${tripId}`)).toBeDefined();
    await runRetention(after(at(30), 24, 1));
    expect(await get(`trips/${tripId}`)).toBeUndefined();
  });

  it("a trip waits for its requests, and an open trip never goes", async () => {
    const tripId = await publish();
    await ask(tripId);
    const late = after(at(30), 24, 1);
    expect((await runRetention(late)).trips).toEqual({ done: 0, held: 1, failed: 0 });
    await db().doc(`trips/${tripId}`).update({ status: "expired" });
    expect((await runRetention(late)).trips).toEqual({ done: 0, held: 1, failed: 0 });
    expect(await get(`trips/${tripId}`)).toBeDefined();
  });
});

describe("the other tables", () => {
  /** path, the field with the clock, months, more fields */
  const ROWS: [string, string, number, DocumentData][] = [
    ["reports/x", "decidedAt", 12, { status: "resolved" }],
    ["disputes/x", "resolvedAt", 12, { status: "resolved" }],
    ["support_requests/x", "closedAt", 12, { status: "closed" }],
    ["sanctions/x", "accountDeletedAt", 12, {}],
    ["admin_audit_logs/x", "at", 24, { hasNote: false }],
    ["audit_log/x", "at", 24, {}],
    ["referrals/x", "createdAt", 24, {}],
    ["account_deletions/x", "deletedAt", 24, {}],
  ];
  it.each(ROWS)("%s: %s + %i months", async (path, field, months, more) => {
    await db().doc(path).set({ ...more, [field]: ts(NOW) });
    await db().doc(`${path}/private/part`).set({ text: "a" });
    await runRetention(after(NOW, months, -1));
    expect(await get(path)).toBeDefined();
    await runRetention(after(NOW, months, 1));
    expect(await get(path)).toBeUndefined();
    if (/^(reports|disputes|support)/.test(path)) expect(await get(`${path}/private/part`)).toBeUndefined();
  });

  it.each(["rate_limits/x", "alert_counts/x", "safety_counts/x"])("%s: 30 days after the last use", async (path) => {
    await db().doc(path).set({ updatedAt: ts(NOW) });
    await runRetention(new Date(NOW.getTime() + 29 * DAY));
    expect(await get(path)).toBeDefined();
    await runRetention(new Date(NOW.getTime() + 31 * DAY));
    expect(await get(path)).toBeUndefined();
  });

  it("an open report, problem or question never goes", async () => {
    const old = { createdAt: ts(NOW), updatedAt: ts(NOW) };
    await db().doc("reports/x").set({ ...old, status: "open", decidedAt: null });
    await db().doc("disputes/x").set({ ...old, status: "open", resolvedAt: null });
    await db().doc("support_requests/x").set({ ...old, status: "answered", closedAt: null });
    await runRetention(after(NOW, 60));
    for (const path of ["reports/x", "disputes/x", "support_requests/x"]) expect(await get(path)).toBeDefined();
  });

  it("the photos of a decided report and problem go with it", async () => {
    await db().doc("reports/x").set({ status: "resolved", decidedAt: ts(NOW) });
    await db().doc("disputes/y").set({ status: "resolved", resolvedAt: ts(NOW) });
    for (const path of ["evidence/reports/x/a.jpg", "evidence/disputes/y/a.jpg", "evidence/reports/xx/a.jpg"]) await file(path);
    await runRetention(after(NOW, 12, 1));
    expect(await exists("evidence/reports/x/a.jpg")).toBe(false);
    expect(await exists("evidence/disputes/y/a.jpg")).toBe(false);
    expect(await exists("evidence/reports/xx/a.jpg")).toBe(true);
  });

  it("the notes of an admin go after 12 months, the rows stay", async () => {
    for (const path of ["admin_audit_logs/x", "sanctions/x"]) {
      await db().doc(path).set({ note: "He called me", hasNote: true, reason: "scam", at: ts(NOW) });
    }
    await runRetention(after(NOW, 12, -1));
    expect((await get("sanctions/x")).note).toBe("He called me");
    await runRetention(after(NOW, 12, 1));
    for (const path of ["admin_audit_logs/x", "sanctions/x"]) {
      expect(await get(path)).toMatchObject({ note: null, hasNote: false, reason: "scam" });
    }
  });

  it("the history of a deleted account starts its 12 months once", async () => {
    await db().doc("sanctions/x").set({ uid: "gone", note: "n", hasNote: true, at: ts(NOW) });
    await clearAdminNotes("gone");
    const first = (await get("sanctions/x")).accountDeletedAt as Timestamp;
    expect(first).toBeInstanceOf(Timestamp);
    await clearAdminNotes("gone");
    expect((await get("sanctions/x")).accountDeletedAt).toEqual(first);
  });
});

describe("how the job runs", () => {
  const logs = async (n: number): Promise<void> => {
    for (let i = 0; i < n; i++) await db().doc(`audit_log/l${i}`).set({ at: ts(NOW) });
  };

  it("a dry run counts the same and changes nothing", async () => {
    const { ended } = await endedOrder();
    await logs(5);
    const late = after(ended, 26);
    const before = await dump(/^$/);
    const counted = await runRetention(late, { dryRun: true, pageSize: 2 });
    expect(await dump(/^$/)).toEqual(before);
    expect(counted.requests).toEqual({ done: 1, held: 0, failed: 0 });
    // Its request would be gone, so the trip counts too.
    expect(counted.trips).toEqual({ done: 1, held: 0, failed: 0 });
    expect(await runRetention(late, { pageSize: 2 })).toEqual(counted);
  });

  it("a dry run keeps the trip of a held request", async () => {
    const { id, ended } = await endedOrder();
    await db().doc("reports/r1").set({ targetType: "conversation", targetId: id, status: "open", createdAt: ts(NOW) });
    expect((await runRetention(after(ended, 26), { dryRun: true })).trips).toEqual({ done: 0, held: 1, failed: 0 });
  });

  it("works in pages, stops when the time is over, and continues later", async () => {
    await logs(7);
    const late = after(NOW, 25);
    expect(await runRetention(late, { maxMillis: 0 })).toEqual({});
    expect(await size("audit_log")).toBe(7);
    expect((await runRetention(late, { pageSize: 3 })).status_log.done).toBe(7);
    expect(await size("audit_log")).toBe(0);
  });

  it("one document that fails does not stop the others, and is tried again", async () => {
    const { id, ended } = await endedOrder();
    await db().doc("referrals/x").set({ createdAt: ts(NOW) });
    const files = vi.spyOn(bucket().constructor.prototype as { deleteFiles: () => Promise<void> }, "deleteFiles");
    files.mockRejectedValue(new Error("storage is down"));
    await expect(runRetention(after(ended, 30))).rejects.toThrow(/retention: \d+ failed/);
    files.mockRestore();
    expect(await get("referrals/x")).toBeUndefined();
    // Files first: the texts are still there, so nothing is half forgotten.
    expect((await get(`trip_requests/${id}`)).item.description).toBe("The blue one");
    await runRetention(after(ended, 30));
    expect(await get(`trip_requests/${id}`)).toBeUndefined();
  });
});

describe("docs/data-retention.md", () => {
  const root = join(__dirname, "..", "..");
  const doc = readFileSync(join(root, "docs", "data-retention.md"), "utf8");
  const rows = new Set([...doc.matchAll(/^\| `([a-z_]+\/?)` \|/gm)].map((m) => m[1]));
  const code = readdirSync(join(root, "functions", "src"))
    .filter((f) => f.endsWith(".ts"))
    .map((f) => readFileSync(join(root, "functions", "src", f), "utf8"))
    .join("\n");

  it("has a row for every collection", () => {
    const rules = readFileSync(join(root, "firestore.rules"), "utf8");
    const used = [
      ...[...code.matchAll(/collection\("([a-z_]+)"\)/g)].map((m) => m[1]),
      ...[...rules.matchAll(/match \/([a-z_]+)\/\{/g)].map((m) => m[1]).filter((name) => name !== "databases"),
    ];
    expect(new Set(used).size).toBeGreaterThan(35);
    expect([...new Set(used)].filter((name) => !rows.has(name))).toEqual([]);
  });

  it("has a row for every storage folder", () => {
    const rules = readFileSync(join(root, "storage.rules"), "utf8");
    const used = [
      ...[...rules.matchAll(/match \/([a-z_]+)\//g)].map((m) => `${m[1]}/`).filter((f) => f !== "b/"),
      ...[...code.matchAll(/["`]([a-z_]+(?:_photos|_uploads)|evidence)\//g)].map((m) => `${m[1]}/`),
    ];
    expect(new Set(used).size).toBeGreaterThan(5);
    expect([...new Set(used)].filter((name) => !rows.has(name))).toEqual([]);
  });
});
