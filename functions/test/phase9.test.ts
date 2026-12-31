/* eslint-disable @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-return,
   @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-call --
   Firestore test data is untyped. */
/**
 * Phase 9: the admin callables, suspension, evidence, blocked words, help
 * requests and the test identity check. Runs against the Firestore, Auth and
 * Storage emulators. Move M22 is checked with the table in orders.test.ts.
 */
import { randomUUID } from "node:crypto";
import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

import { DocumentData, GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { afterAll, afterEach, beforeEach, describe, expect, it, vi } from "vitest";

import { deleteMyAccountHandler } from "../src/account";
import { ADMIN_HANDLERS } from "../src/admin";
import { DEFAULT_POLICY_VERSIONS } from "../src/config";
import { adminGetHandler, adminGetPhotoHandler, adminListHandler, adminOverviewHandler, buckets, qatarDayStart } from "../src/admin_read";
import { blockUserHandler, sendMessageHandler, sharePhoneHandler, stopSharingPhoneHandler } from "../src/chat";
import { reportContentHandler, reportId as reportKey } from "../src/discovery";
import { copyDisputeEvidence, copyReportEvidence, runEvidenceCleanup } from "../src/evidence";
import { adminAuth, bucket, db } from "../src/firebase";
import { requestIdentityCheckHandler } from "../src/identity";
import * as images from "../src/images";
import { findWords, DEFAULT_WORDS } from "../src/moderation";
import { runRetention } from "../src/retention";
import { AFTER_PURCHASE, BEFORE_PURCHASE, ORDER_STATUSES } from "../src/order_moves";
import {
  addDisputeStatementHandler, advanceOrderHandler, createDeliveryCodeHandler, openDisputeHandler, submitDeliveryCodeHandler,
} from "../src/orders";
import { createProfileHandler } from "../src/profile";
import { acceptOfferHandler, createRequestHandler, makeOfferHandler, requestPhotoPath, syncTripRequests } from "../src/requests";
import { blockIdentifiers, startRejoinBlock } from "../src/rejoin";
import { createSupportRequestHandler, replySupportHandler } from "../src/support";
import { cleanUpSuspended, runSuspensionCleanup } from "../src/suspension";
import { publishTripHandler, updateTripHandler } from "../src/trips";
import { makeAdmin, suspend } from "./helpers/accounts";
import { realJpeg } from "./helpers/images";

const HOUR = 3600_000;
const DAY = 24 * HOUR;
const NOW = new Date("2027-01-10T09:00:00Z");
const at = (hours: number): Date => new Date(NOW.getTime() + hours * HOUR);

type Handler = (r: CallableRequest<unknown>, now?: Date) => Promise<unknown>;
function call(uid: string | null, data: unknown = {}, token: Record<string, unknown> = {}): CallableRequest<unknown> {
  return {
    data,
    auth: uid ? { uid, token: { auth_time: Math.floor(Date.now() / 1000), ...token } } : undefined,
  } as unknown as CallableRequest<unknown>;
}
const boss = (data: unknown = {}): CallableRequest<unknown> => call("boss", data, { admin: true });
async function expectCode(promise: Promise<unknown>, code: string, message?: string): Promise<void> {
  await expect(promise).rejects.toMatchObject(message ? { code, message } : { code });
}
const get = async (path: string): Promise<any> => (await db().doc(path).get()).data(); // eslint-disable-line @typescript-eslint/no-explicit-any
const all = async (name: string): Promise<any[]> => // eslint-disable-line @typescript-eslint/no-explicit-any
  (await db().collection(name).get()).docs.map((d) => ({ id: d.id, ...d.data() }));
const logged = async (): Promise<string[]> => (await all("admin_audit_logs")).map((e) => String(e.action)).sort();
const exists = async (path: string): Promise<boolean> => (await bucket().file(path).exists())[0];

beforeEach(async () => {
  await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-bilmarra/databases/(default)/documents`,
    { method: "DELETE" },
  );
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
  await bucket().deleteFiles({ force: true });
  const phones = { trav: "+97455500001", cust: "+97455500002", cust2: "+97455500003" };
  for (const [uid, phoneNumber] of Object.entries(phones)) {
    await adminAuth().createUser({ uid, email: `${uid}@example.com`, emailVerified: true, phoneNumber });
    await db().doc(`users/${uid}`).set({
      displayName: `Name ${uid}`, photoPath: null, city: "doha", bio: "Hello", verificationLevel: 1,
      ratingAvg: 0, ratingCount: 0, completedOrders: 0, createdAt: Timestamp.fromMillis(NOW.getTime() - 60 * DAY),
    });
    await db().doc(`user_private/${uid}`).set({ preferredLanguage: "en" });
  }
  await makeAdmin("boss");
  await db().doc("places/villaggio").set({
    name: { ar: "فيلاجيو", en: "Villaggio Mall" }, category: "malls", areaId: "al_rayyan",
    areaName: { ar: "الريان", en: "Al Rayyan" }, point: new GeoPoint(25.26, 51.44),
  });
});
afterEach(() => {
  vi.restoreAllMocks();
  vi.unstubAllEnvs();
});
afterAll(async () => {
  await bucket().deleteFiles({ force: true });
});

const tripInput = (notes: string | null = null): Record<string, unknown> => ({
  placeId: "villaggio", category: "malls", departureAt: at(2).getTime(), expectedReturnAt: at(30).getTime(),
  startAreaId: "doha", deliveryMethods: ["meetPublic"],
  capacity: { maxRequests: 3, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 }, minServiceFeeQar: 10, notes,
});
const publish = async (notes: string | null = null): Promise<string> =>
  (await publishTripHandler(call("trav", tripInput(notes)), NOW)).tripId;
const ask = async (tripId: string, uid = "cust", more: Record<string, unknown> = {}): Promise<string> =>
  (
    await createRequestHandler(
      call(uid, {
        tripId, itemName: "Perfume", description: null, quantity: 1, estimatedPriceQar: 40, maxBudgetQar: 50,
        suggestedFeeQar: 15, productUrl: null, brand: null, altAllowed: true, deliveryMethod: "meetPublic",
        instructions: null, allowedItemConfirmed: true, ...more,
      }),
      NOW,
    )
  ).requestId;
const agreed = async (): Promise<{ id: string; tripId: string }> => {
  const tripId = await publish();
  const id = await ask(tripId);
  await acceptOfferHandler(call("trav", { requestId: id, offerId: (await get(`trip_requests/${id}`)).openOfferId, feeQar: 15 }), NOW);
  return { id, tripId };
};
const buy = (id: string): Promise<unknown> =>
  advanceOrderHandler(call("trav", { orderId: id, fromStatus: "traveler_accepted", toStatus: "item_purchased" }), at(3));
const hold = async (id: string): Promise<string> => {
  await openDisputeHandler(call("cust", { orderId: id, fromStatus: "item_purchased", reason: "wrong_item", note: "It is tea" }), at(4));
  return String((await get(`orders/${id}`)).dispute.id);
};
const say = (uid: string, id: string, text: string): Promise<unknown> =>
  sendMessageHandler(call(uid, { requestId: id, clientMessageId: randomUUID(), kind: "text", text }), NOW);
const help = async (uid = "cust", more: Record<string, unknown> = {}): Promise<string> =>
  (await createSupportRequestHandler(call(uid, { topic: "other", text: "How do I change my name?", ...more }), NOW)).supportId;
/** A photo message with a real file, as the chat stores it. */
const chatPhoto = async (requestId: string, name = "p1", photo: Buffer | null = null): Promise<string> => {
  const path = `chat_photos/${requestId}/${name}.jpg`;
  await bucket().file(path).save(photo ?? (await realJpeg()), { contentType: "image/jpeg" });
  await db().doc(`conversations/${requestId}/messages/${name}`).set({
    senderId: "cust", kind: "photo", text: null, photoPath: path, createdAt: Timestamp.fromDate(NOW), seq: 99,
  });
  return path;
};

/** Every system report about one trip or request. */
const systemReports = async (targetId: string): Promise<any[]> => // eslint-disable-line @typescript-eslint/no-explicit-any
  (await all("reports")).filter((x) => x.source === "system" && x.targetId === targetId);

// ================================================================= access

/** Valid input and the log action for each callable; made fresh per test. */
const CASES: Record<keyof typeof ADMIN_HANDLERS, { setup?: () => Promise<Record<string, unknown>>; data?: object; log: string[] }> = {
  adminOverview: { data: { days: 7 }, log: [] },
  adminList: { data: { kind: "users" }, log: [] },
  adminGet: { data: { kind: "user", id: "cust" }, log: [] },
  adminGetPhoto: {
    setup: async () => {
      await bucket().file("users/cust/avatar.jpg").save(await realJpeg());
      await db().doc("users/cust").update({ photoPath: "users/cust/avatar.jpg" });
      return { kind: "profile", id: "cust" };
    },
    log: ["view_photo"],
  },
  adminRevealContact: { data: { uid: "cust" }, log: ["view_contact"] },
  decideReport: {
    setup: async () => {
      await reportContentHandler(call("cust", { targetType: "trip", targetId: await publish(), reason: "scam", note: null }));
      return { reportId: (await all("reports"))[0].id, decision: "resolved", note: "Looked at it" };
    },
    log: ["decide_report"],
  },
  resolveDispute: {
    setup: async () => {
      const { id } = await agreed();
      await buy(id);
      return { orderId: id, disputeId: await hold(id), result: "completed", note: "Both agree now" };
    },
    log: ["resolve_dispute"],
  },
  moderateReview: {
    setup: async () => {
      await db().doc("reviews/r1").set({ fromUid: "cust", toUid: "trav", toRole: "traveler", state: "published", scores: { overall: 1 }, publishedAt: Timestamp.now() });
      return { reviewId: "r1", hide: true, reason: "offensive" };
    },
    log: ["hide_review"],
  },
  setSuspension: { data: { uid: "cust", suspended: true, reason: "scam", note: "Three reports" }, log: ["suspend"] },
  clearProfileContent: { data: { uid: "cust", field: "bio", reason: "offensive" }, log: ["clear_bio"] },
  adminCancelTrip: { setup: async () => ({ tripId: await publish(), reason: "scam" }), log: ["cancel_trip"] },
  adminCancelRequest: { setup: async () => ({ requestId: await ask(await publish()), reason: "scam" }), log: ["cancel_request"] },
  decideIdentityCheck: {
    setup: async () => {
      vi.stubEnv("FUNCTIONS_EMULATOR", "true");
      await requestIdentityCheckHandler(call("cust"));
      return { uid: "cust", decision: "approve" };
    },
    log: ["identity_approve"],
  },
  answerSupport: { setup: async () => ({ supportId: await help(), text: "Open your profile." }), log: ["answer_support"] },
  closeSupport: { setup: async () => ({ supportId: await help() }), log: ["close_support"] },
  removeRejoinBlock: {
    setup: async () => {
      await adminAuth().createUser({ uid: "gone", email: "gone@test.dev", emailVerified: true });
      await db().doc("account_status/gone").set({ suspended: true, reason: "scam" });
      await blockIdentifiers("gone");
      await startRejoinBlock("gone");
      return { contact: "gone@test.dev", all: false, note: "Appeal accepted" };
    },
    log: ["remove_rejoin_block"],
  },
  lookedAtSignal: {
    setup: async () => {
      await db().doc("safety_signals/cust").set({ uid: "cust", status: "open", signals: [], openedAt: Timestamp.now(), lookedAt: null });
      return { uid: "cust", note: "They know each other" };
    },
    log: ["looked_at_signal"],
  },
  updateBlockedWords: { data: { refuse: ["drugs"], check: [] }, log: ["update_words"] },
  updateSettings: { data: { referralEnabled: false }, log: ["update_settings"] },
};
const NAMES = Object.keys(ADMIN_HANDLERS) as (keyof typeof ADMIN_HANDLERS)[];

describe("who may use the dashboard", () => {
  it("every admin callable is exported from index.ts and has a case here", () => {
    const index = readFileSync(join(__dirname, "../src/index.ts"), "utf8");
    expect(Object.keys(CASES).sort()).toEqual([...NAMES].sort());
    for (const name of NAMES) expect(index).toMatch(new RegExp(`export const ${name} = adminCall\\("${name}"(, idOptions)?\\);`));
  });

  it.each(NAMES)("%s: only a live admin; one log entry; a repeat adds no change entry", async (name) => {
    const { setup, data, log } = CASES[name];
    const input = setup ? await setup() : data;
    const handler: Handler = ADMIN_HANDLERS[name];
    const old = Math.floor(Date.now() / 1000) - 13 * 3600;
    await makeAdmin("removed");
    await adminAuth().setCustomUserClaims("removed", null);
    await makeAdmin("unverified");
    await adminAuth().updateUser("unverified", { emailVerified: false });
    await makeAdmin("off");
    await adminAuth().updateUser("off", { disabled: true });

    await expectCode(handler(call(null, input), NOW), "unauthenticated");
    await expectCode(handler(call("cust2", input), NOW), "permission-denied", "admin-only");
    await expectCode(handler(call("cust2", input, { admin: true }), NOW), "permission-denied", "admin-only");
    await expectCode(handler(call("boss", input, { admin: "true" }), NOW), "permission-denied", "admin-only");
    for (const uid of ["removed", "off", "nobody"]) {
      await expectCode(handler(call(uid, input, { admin: true }), NOW), "permission-denied", "admin-only");
    }
    await expectCode(handler(call("unverified", input, { admin: true }), NOW), "permission-denied", "email-not-verified");
    await expectCode(handler(call("boss", input, { admin: true, auth_time: old }), NOW), "unauthenticated", "sign-in-again");
    expect(await logged()).toEqual([]);

    await handler(boss(input), NOW);
    const entries = await all("admin_audit_logs");
    expect(entries.map((e) => e.action)).toEqual(log);
    for (const e of entries) {
      expect(e).toMatchObject({ adminUid: "boss" });
      expect(e.at).toBeInstanceOf(Timestamp);
      expect(JSON.stringify(e)).not.toMatch(/@example\.com|\+974/);
    }
    // Reading twice is two looks, and a second answer is a new answer.
    if (log.length === 0 || log[0].startsWith("view_") || name === "answerSupport") return;
    await handler(boss(input), NOW).catch((e: { code: string }) => expect(e.code).toBe(name === "removeRejoinBlock" ? "not-found" : "failed-precondition"),
    );
    expect(await logged()).toEqual(log);
  });

  it("a session ended by revoking the tokens is refused", async () => {
    vi.spyOn(adminAuth(), "getUser").mockResolvedValue({
      disabled: false, emailVerified: true, customClaims: { admin: true },
      tokensValidAfterTime: new Date(Date.now() + 5000).toUTCString(),
    } as never);
    await expectCode(adminListHandler(boss({ kind: "users" })), "unauthenticated", "sign-in-again");
  });

  it("an admin decides nothing about their own app account, and reads nothing private of it", async () => {
    vi.stubEnv("FUNCTIONS_EMULATOR", "true");
    const { id: requestId, tripId } = await agreed();
    const supportId = await help();
    await requestIdentityCheckHandler(call("cust"));
    await reportContentHandler(call("cust2", { targetType: "user", targetId: "cust", reason: "scam", note: null }));
    const reportId = reportKey("cust2", "user", "cust");
    await db().doc(`reports/${reportId}`).update({ evidence: [{ photoPath: "users/cust/avatar.jpg" }] });
    await db().doc("reviews/r1").set({ fromUid: "cust2", toUid: "cust", toRole: "customer", state: "published", scores: { overall: 1 }, publishedAt: Timestamp.now() });
    await buy(requestId);
    const disputeId = await hold(requestId);
    for (const uid of ["cust", "trav"]) await db().doc(`admin_accounts/${uid}`).set({ adminUid: "boss" });
    const cases: [Handler, object][] = [
      [ADMIN_HANDLERS.setSuspension, { uid: "cust", suspended: true, reason: "scam", note: "Note here" }],
      [ADMIN_HANDLERS.adminCancelRequest, { requestId, reason: "scam" }],
      [ADMIN_HANDLERS.adminRevealContact, { uid: "cust" }],
      [ADMIN_HANDLERS.clearProfileContent, { uid: "cust", field: "bio", reason: "scam" }],
      [ADMIN_HANDLERS.answerSupport, { supportId, text: "Hello" }],
      [ADMIN_HANDLERS.closeSupport, { supportId }],
      [ADMIN_HANDLERS.adminGet, { kind: "support", id: supportId }],
      [ADMIN_HANDLERS.adminGet, { kind: "request", id: requestId }],
      [ADMIN_HANDLERS.adminGet, { kind: "report", id: reportId }],
      [ADMIN_HANDLERS.adminGet, { kind: "problem", id: disputeId }],
      [ADMIN_HANDLERS.adminGet, { kind: "identity", id: "cust" }],
      [ADMIN_HANDLERS.adminGet, { kind: "user", id: "cust" }],
      [ADMIN_HANDLERS.adminGetPhoto, { kind: "report", id: reportId, index: 0 }],
      [ADMIN_HANDLERS.decideReport, { reportId, decision: "dismissed", note: "Nothing" }],
      [ADMIN_HANDLERS.resolveDispute, { orderId: requestId, disputeId, result: "completed", note: "Note here" }],
      [ADMIN_HANDLERS.moderateReview, { reviewId: "r1", hide: true, reason: "offensive" }],
      [ADMIN_HANDLERS.adminCancelTrip, { tripId, reason: "scam" }],
      [ADMIN_HANDLERS.decideIdentityCheck, { uid: "cust", decision: "approve" }],
      [ADMIN_HANDLERS.adminList, { kind: "log", userId: "cust" }],
      [ADMIN_HANDLERS.adminList, { kind: "reports", userId: "cust" }],
    ];
    for (const [handler, data] of cases) await expectCode(handler(boss(data), NOW), "permission-denied", "own-content");
    expect(await logged()).toEqual([]);
  });

  it("the lists never say who reported the admin's own app account", async () => {
    await db().doc("admin_accounts/cust").set({ adminUid: "boss" });
    const report = (uid: string, targetId: string): Promise<unknown> =>
      reportContentHandler(call(uid, { targetType: "user", targetId, reason: "scam", note: null }));
    await report("trav", "cust");
    await report("cust2", "trav");
    // Written by the other admin.
    await makeAdmin("boss2");
    await adminGetHandler(call("boss2", { kind: "report", id: reportKey("trav", "user", "cust") }, { admin: true }));
    await adminGetHandler(call("boss2", { kind: "report", id: reportKey("cust2", "user", "trav") }, { admin: true }));
    const reports = await adminListHandler(boss({ kind: "reports" }));
    const log = await adminListHandler(boss({ kind: "log" }));
    for (const list of [reports, log]) {
      expect(list.rows).toHaveLength(2);
      const own = list.rows.filter((x: { own?: boolean }) => x.own);
      expect(own).toEqual([{ id: null, own: true, at: expect.any(Number) }]);
      expect(JSON.stringify(list)).not.toContain(reportKey("trav", "user", "cust"));
      expect(JSON.stringify(list)).toContain(reportKey("cust2", "user", "trav"));
    }
    // Neither does the place where the next page starts.
    const batch = db().batch();
    for (let i = 0; i < 26; i++) {
      batch.set(db().doc(`reports/n${i}`), {
        reporterId: "cust2", reportedUid: i === 24 ? "cust" : "trav", targetType: "trip", targetId: "t", reason: "scam",
        status: "open", createdAt: Timestamp.fromMillis(Date.now() + DAY - i),
      });
    }
    await batch.commit();
    const page = await adminListHandler(boss({ kind: "reports" }));
    expect(page.rows[24]).toMatchObject({ id: null, own: true });
    expect(page.next).toBe("n23");
    // A whole page of hidden rows does not end the list.
    const hidden = db().batch();
    for (let i = 0; i < 25; i++) hidden.update(db().doc(`reports/n${i}`), { reportedUid: "cust" });
    await hidden.commit();
    const after = await adminListHandler(boss({ kind: "reports" }));
    expect(after.rows.map((x: { id: string | null }) => x.id)).toContain("n25");
    expect(JSON.stringify(after)).not.toContain(reportKey("trav", "user", "cust"));
  });

  it("an admin account cannot have an app profile, and cannot be suspended", async () => {
    await expectCode(
      createProfileHandler(call("boss", {
        displayName: "Boss", city: "doha", preferredLanguage: "en", bio: null, ageConfirmed18: true,
        acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
      })),
      "permission-denied",
      "admin-account",
    );
    await adminAuth().setCustomUserClaims("cust", { admin: true });
    await expectCode(
      ADMIN_HANDLERS.setSuspension(boss({ uid: "cust", suspended: true, reason: "scam", note: "Note here" })),
      "permission-denied",
      "target-is-admin",
    );
  });

  it("bad input is refused", async () => {
    const bad: [Handler, object, string][] = [
      [adminOverviewHandler, { days: 8 }, "invalid-days"],
      [adminListHandler, { kind: "order_secrets" }, "invalid-kind"],
      [adminListHandler, { kind: "trips", status: "secret" }, "invalid-status"],
      [adminListHandler, { kind: "trips", search: "x" }, "invalid-search"],
      [adminListHandler, { kind: "trips", cursor: "../x" }, "invalid-cursor"],
      [adminListHandler, { kind: "trips", cursor: "missing" }, "invalid-cursor"],
      [adminGetHandler, { kind: "user_private", id: "cust" }, "invalid-kind"],
      [ADMIN_HANDLERS.setSuspension, { uid: "cust", suspended: true, reason: "scam", note: "  no " }, "invalid-note"],
      [ADMIN_HANDLERS.setSuspension, { uid: "cust", suspended: true, reason: "boring", note: "Note here" }, "invalid-reason"],
      [ADMIN_HANDLERS.updateSettings, { internationalTripsEnabled: true }, "invalid-internationalTripsEnabled"],
      [ADMIN_HANDLERS.updateSettings, { referralEnabled: true, restrictedCategoriesEnabled: true }, "invalid-restrictedCategoriesEnabled"],
      [ADMIN_HANDLERS.updateBlockedWords, { refuse: ["a"], check: [] }, "invalid-refuse"],
      [ADMIN_HANDLERS.updateBlockedWords, { refuse: [], check: ["123"] }, "invalid-check"],
    ];
    for (const [handler, data, message] of bad) await expectCode(handler(boss(data)), "invalid-argument", message);
    expect(await logged()).toEqual([]);
  });
});

// ============================================================= suspension

const SUSPEND = { uid: "trav", suspended: true, reason: "scam", note: "Three reports" };

describe("suspension", () => {
  it("sets the hidden state, the person's own banner, the history; lifting takes it back", async () => {
    await ADMIN_HANDLERS.setSuspension(boss(SUSPEND));
    expect(await get("account_status/trav")).toMatchObject({ suspended: true, reason: "scam", cleanupDone: false });
    const own = (await get("user_private/trav")).suspension as Record<string, unknown>;
    expect(own).toMatchObject({ reason: "scam" });
    expect(Object.keys(own).sort()).toEqual(["at", "reason"]);
    expect(JSON.stringify(await get("users/trav"))).not.toMatch(/suspen|scam/);
    // A repeat writes nothing.
    await ADMIN_HANDLERS.setSuspension(boss(SUSPEND));
    expect(await logged()).toEqual(["suspend"]);
    await ADMIN_HANDLERS.setSuspension(boss({ uid: "trav", suspended: false, note: "It was a mistake" }));
    expect(await get("account_status/trav")).toMatchObject({ suspended: false, cleanupDone: null });
    expect((await get("user_private/trav")).suspension).toBeNull();
    expect((await all("sanctions")).map((s) => s.action).sort()).toEqual(["lifted", "suspended"]);
  });

  it("closes requests and trips; other people see only a neutral close", async () => {
    const tripId = await publish();
    const id = await ask(tripId);
    await suspend("trav");
    expect(await cleanUpSuspended("trav", NOW)).toEqual({ requests: 1, trips: 1, finished: true });
    const seen = [await get(`trip_requests/${id}`), await get(`conversations/${id}`), ...(await all("notifications"))];
    expect(seen[0]).toMatchObject({ status: "cancelled", closeReason: "closed" });
    expect(JSON.stringify(seen)).not.toMatch(/suspen|admin/i);
    expect(await cleanUpSuspended("trav", NOW)).toEqual({ requests: 0, trips: 0, finished: true });
    await expectCode(createRequestHandler(call("cust2", { tripId, itemName: "X" }), NOW), "invalid-argument");
  });

  it("no new request to a suspended traveler, before the clean-up ran", async () => {
    const tripId = await publish();
    await suspend("trav");
    await expectCode(ask(tripId), "failed-precondition", "trip-closed");
  });

  it("an error half way: the job finishes it; one failing person does not stop the others", async () => {
    const tripId = await publish();
    const id = await ask(tripId);
    await suspend("trav");
    await suspend("cust2");
    const real = db().runTransaction.bind(db());
    const spy = vi.spyOn(db(), "runTransaction").mockRejectedValueOnce(new Error("offline"));
    await expect(cleanUpSuspended("trav", NOW)).rejects.toThrow("offline");
    spy.mockImplementation(real);
    expect(await get("account_status/trav")).toMatchObject({ cleanupDone: false });
    expect((await get(`trip_requests/${id}`)).status).toBe("submitted");
    // The first person fails, the other one is finished.
    spy.mockRejectedValueOnce(new Error("offline"));
    expect(await runSuspensionCleanup(NOW, 1)).toEqual({ finished: 1, failed: 1 });
    expect(await runSuspensionCleanup(NOW, 1)).toEqual({ finished: 1, failed: 0 });
    expect((await get(`trip_requests/${id}`)).status).toBe("cancelled");
    expect((await get(`trips/${tripId}`)).status).toBe("cancelled");
    expect(await runSuspensionCleanup(NOW)).toEqual({ finished: 0, failed: 0 });
  });

  it("an error after the request was closed: the next run closes the trip", async () => {
    const tripId = await publish();
    const id = await ask(tripId);
    await suspend("trav");
    const real = db().runTransaction.bind(db());
    vi.spyOn(db(), "runTransaction").mockImplementation(real).mockImplementationOnce(real).mockRejectedValueOnce(new Error("offline"));
    await expect(cleanUpSuspended("trav", NOW)).rejects.toThrow("offline");
    const state = async (): Promise<unknown[]> => [
      (await get(`trip_requests/${id}`)).status, (await get(`trips/${tripId}`)).status, (await get("account_status/trav")).cleanupDone,
    ];
    expect(await state()).toEqual(["cancelled", "published", false]);
    expect(await runSuspensionCleanup(NOW)).toEqual({ finished: 1, failed: 0 });
    expect(await state()).toEqual(["cancelled", "cancelled", true]);
  });

  it("lifting it after the first step keeps the trip", async () => {
    const tripId = await publish();
    await ask(tripId);
    await suspend("trav");
    const real = db().runTransaction.bind(db()) as (f: unknown) => Promise<unknown>;
    vi.spyOn(db(), "runTransaction").mockImplementation(real).mockImplementationOnce((async (f: unknown) => {
      const done = await real(f);
      await suspend("trav", false);
      return done;
    }));
    expect(await cleanUpSuspended("trav", NOW)).toEqual({ requests: 1, trips: 0, finished: false });
    expect((await get(`trips/${tripId}`)).status).toBe("published");
  });

  it("a person who is not suspended: nothing is closed", async () => {
    const tripId = await publish();
    await suspend("trav", false);
    expect(await cleanUpSuspended("trav", NOW)).toEqual({ requests: 0, trips: 0, finished: false });
    expect((await get(`trips/${tripId}`)).status).toBe("published");
  });

  it("what a suspended person can still do, and what not (D4)", async () => {
    const { id, tripId } = await agreed();
    await sharePhoneHandler(call("trav", { requestId: id }), NOW);
    await buy(id);
    const disputeId = await hold(id);
    await suspend("trav");
    await expectCode(say("trav", id, "Hello"), "permission-denied", "account-suspended");
    await expectCode(publish(), "permission-denied", "account-suspended");
    await expectCode(updateTripHandler(call("trav", { tripId, ...tripInput() }), NOW), "permission-denied", "account-suspended");
    await expectCode(
      reportContentHandler(call("trav", { targetType: "user", targetId: "cust", reason: "scam", note: null })),
      "permission-denied",
      "account-suspended",
    );
    vi.stubEnv("FUNCTIONS_EMULATOR", "true");
    await expectCode(requestIdentityCheckHandler(call("trav")), "permission-denied", "account-suspended");
    await help("trav", { topic: "suspension", orderId: id });
    await addDisputeStatementHandler(call("trav", { orderId: id, disputeId, reason: "other", note: "It was coffee" }), at(5));
    await stopSharingPhoneHandler(call("trav", { requestId: id }), at(5));
    await blockUserHandler(call("trav", { requestId: id }), at(5));
    await deleteMyAccountHandler(call("trav"));
    expect(await get("account_status/trav")).toBeUndefined();
  });

  it("a deleted account: the notes go (history and log); id, reason and dates stay", async () => {
    await ADMIN_HANDLERS.setSuspension(boss(SUSPEND));
    await ADMIN_HANDLERS.clearProfileContent(boss({ uid: "cust", field: "bio", reason: "scam", note: "About Cust" }));
    await deleteMyAccountHandler(call("trav"));
    expect(await all("sanctions")).toMatchObject([{ uid: "trav", reason: "scam", note: null }]);
    const log = await all("admin_audit_logs");
    expect(log.find((e) => e.targetUid === "trav")).toMatchObject({ action: "suspend", reason: "scam", note: null });
    expect(log.find((e) => e.targetUid === "cust")).toMatchObject({ note: "About Cust" });
  });

  it("both people of an order are in the log: the note goes with either of them", async () => {
    const { id } = await agreed();
    await adminGetHandler(boss({ kind: "request", id }));
    await ADMIN_HANDLERS.adminCancelRequest(boss({ requestId: id, reason: "scam", note: "Trav lied" }), NOW);
    const about = async (): Promise<DocumentData[]> =>
      (await all("admin_audit_logs")).map(({ action, targetUids, note }) => ({ action, targetUids: [...targetUids].sort(), note }));
    const both = ["cust", "trav"];
    expect(await about()).toEqual(expect.arrayContaining([
      { action: "view_request", targetUids: both, note: null },
      { action: "cancel_request", targetUids: both, note: "Trav lied" },
    ]));
    await deleteMyAccountHandler(call("trav"));
    expect(JSON.stringify(await about())).not.toContain("Trav lied");
  });

  /** ADR 0014: the full list. A new callable checks the person or is added here on purpose. */
  it("every callable of the app refuses a suspended person, except this list", () => {
    const FREE = [
      "refreshVerification", "deleteMyAccount", "markConversationRead", "stopSharingPhone", "blockUser", "unblockUser",
      "addDisputeStatement", "unregisterDevice", "createSupportRequest", "replySupport",
    ];
    const folder = join(__dirname, "../src");
    const code = readdirSync(folder).filter((f) => f.endsWith(".ts")).map((f) => readFileSync(join(folder, f), "utf8"));
    const names = [...code.join("\n").matchAll(/^export const (\w+) = onCall\(\w+, (?:\(request\) => |countingRefusals\()?(\w+)/gm)];
    // None is written in a way this pattern does not see. The one more makes the admin callables.
    expect(code.join("\n").match(/\bonCall\(/g)).toHaveLength(names.length + 1);
    expect(names).toHaveLength(41);
    const unchecked = names
      .filter(([, , handler]) => {
        const file = code.find((c) => c.includes(`function ${handler}(`))!;
        const body = file.slice(file.indexOf(`function ${handler}(`)).split(/\n}\n/)[0];
        if (/requireActive\(|"account-suspended"|readOwnedTrip\(|needActiveProfile: true/.test(body)) return false;
        return !body.includes("readAsParty(") || body.includes("suspendedToo: true");
      })
      .map(([, name]) => name);
    expect(unchecked.sort()).toEqual([...FREE].sort());
  });
});

describe("the fields that start the clock of old data (Phase 10, D1)", () => {
  it("are written by the real decisions, and the daily job finds them", async () => {
    const { id } = await agreed();
    await buy(id);
    const disputeId = await hold(id);
    await ADMIN_HANDLERS.resolveDispute(boss({ orderId: id, disputeId, result: "completed", note: "Both agree now" }), NOW);
    await reportContentHandler(call("cust", { targetType: "user", targetId: "trav", reason: "scam", note: null }));
    const reportId = reportKey("cust", "user", "trav");
    await ADMIN_HANDLERS.decideReport(boss({ reportId, decision: "resolved", note: "Looked at it" }), NOW);
    const supportId = await help();
    await ADMIN_HANDLERS.closeSupport(boss({ supportId }), NOW);
    await ADMIN_HANDLERS.setSuspension(boss({ uid: "trav", suspended: true, reason: "scam", note: "Three reports" }), NOW);
    const paths = [`disputes/${disputeId}`, `reports/${reportId}`, `support_requests/${supportId}`];
    // The server clock and NOW both start clocks here.
    const days = (from: number, n: number): Date => new Date(from + n * DAY);
    await runRetention(days(Math.min(Date.now(), NOW.getTime()), 330));
    for (const path of paths) expect(await get(path), path).toBeDefined();
    expect(await all("rate_limits")).toEqual([]);
    await runRetention(days(Math.max(Date.now(), NOW.getTime()), 400));
    for (const path of paths) expect(await get(path), path).toBeUndefined();
    for (const name of ["admin_audit_logs", "sanctions"]) {
      const rows = await all(name);
      expect(rows.length).toBeGreaterThan(0);
      for (const row of rows) expect(row.note ?? null).toBeNull();
    }
  });

  it("every callable with free text counts a refused text", () => {
    const index = readFileSync(join(__dirname, "../src/index.ts"), "utf8");
    const wrapped = [...index.matchAll(/^export const (\w+) = onCall\(\w+, countingRefusals\(/gm)].map((m) => m[1]);
    expect(wrapped.sort()).toEqual(["createProfile", "createRequest", "makeOffer", "publishTrip", "sendMessage", "setMeetingPoint", "submitReview", "updateProfile", "updateTrip"]);
  });
});

// ================================================== removing trips, orders

describe("removing a trip or request (D3)", () => {
  it("a trip: the traveler is told, customers see a neutral close", async () => {
    const tripId = await publish();
    const id = await ask(tripId);
    await ADMIN_HANDLERS.adminCancelTrip(boss({ tripId, reason: "prohibited_item", note: "Sells weapons" }), NOW);
    expect(await get(`trips/${tripId}`)).toMatchObject({ status: "cancelled", cancelledBy: "admin" });
    await syncTripRequests(tripId);
    const request = await get(`trip_requests/${id}`);
    expect(request).toMatchObject({ status: "cancelled", closeReason: "closed" });
    const news = await all("notifications");
    expect(news.filter((n) => n.uid === "trav").map((n) => n.type)).toContain("trip_removed");
    expect(JSON.stringify([request, news.filter((n) => n.uid === "cust"), await get(`trips_public/${tripId}`)])).not.toMatch(/admin|weapon|boss/i);
    // Twice: nothing more.
    await ADMIN_HANDLERS.adminCancelTrip(boss({ tripId, reason: "scam" }), NOW);
    expect(await logged()).toEqual(["cancel_trip"]);
  });

  it("not when an item was bought, or the trip ended", async () => {
    const { id, tripId } = await agreed();
    await buy(id);
    await expectCode(ADMIN_HANDLERS.adminCancelTrip(boss({ tripId, reason: "scam" }), NOW), "failed-precondition", "has-purchased-orders");
    await hold(id);
    await expectCode(ADMIN_HANDLERS.adminCancelTrip(boss({ tripId, reason: "scam" }), NOW), "failed-precondition", "has-purchased-orders");
    await db().doc(`trips/${tripId}`).update({ status: "completed" });
    await expectCode(ADMIN_HANDLERS.adminCancelTrip(boss({ tripId, reason: "scam" }), NOW), "failed-precondition", "trip-ended");
    expect(await logged()).toEqual([]);
  });

  it.each(ORDER_STATUSES)("an order at %s: only before purchase", async (status) => {
    const { id, tripId } = await agreed();
    await db().doc(`orders/${id}`).update({ status });
    await db().doc(`trip_requests/${id}`).update({ orderStatus: status });
    const run = ADMIN_HANDLERS.adminCancelRequest(boss({ requestId: id, reason: "scam", note: "Bad item" }), at(1));
    if (status === "cancelled") {
      await run;
      expect(await logged()).toEqual([]);
    } else if (!BEFORE_PURCHASE.includes(status)) {
      await expectCode(run, "failed-precondition", "move-not-allowed");
      expect(await logged()).toEqual([]);
      if (AFTER_PURCHASE.includes(status)) expect((await get(`orders/${id}`)).status).toBe(status);
    } else {
      await run;
      expect(await get(`orders/${id}`)).toMatchObject({ status: "cancelled", closeReason: "closed" });
      expect((await get(`trips/${tripId}`)).acceptedRequests).toBe(0);
      const events = (await db().collection(`orders/${id}/events`).get()).docs.map((d) => d.data());
      const visible = [await get(`orders/${id}`), await get(`trip_requests/${id}`), await get(`conversations/${id}`), events, await all("notifications")];
      expect(JSON.stringify(visible)).not.toMatch(/admin|boss|scam|Bad item/i);
      expect(await logged()).toEqual(["cancel_request"]);
    }
  });
});

// ================================================== reports and evidence

describe("reports", () => {
  it("a person: not yourself; suspended and missing look the same; the profile is copied", async () => {
    const report = (targetId: string): Promise<unknown> =>
      reportContentHandler(call("cust", { targetType: "user", targetId, reason: "offensive", note: null }));
    await suspend("cust2");
    await expectCode(report("cust"), "invalid-argument", "invalid-targetId");
    await expectCode(report("cust2"), "not-found", "target-not-found");
    await expectCode(report("missing"), "not-found", "target-not-found");
    await report("trav");
    expect(await get(`reports/${reportKey("cust", "user", "trav")}`)).toMatchObject({ reportedUid: "trav", status: "open", evidence: [{ text: "Name trav\nHello" }] });
  });

  it("the page: both people, how many different reporters, and a decision that is final", async () => {
    const tripId = await publish("I bring everything");
    for (const uid of ["cust", "cust2"]) {
      await reportContentHandler(call(uid, { targetType: "trip", targetId: tripId, reason: "scam", note: "Fake" }));
    }
    const page = await adminGetHandler(boss({ kind: "report", id: reportKey("cust", "trip", tripId) }));
    expect(page).toMatchObject({
      status: "open", differentReporters: 2, reported: { uid: "trav", suspended: false }, reporter: { uid: "cust" },
      evidence: [{ text: "I bring everything", photo: null }],
    });
    expect(JSON.stringify(page)).not.toMatch(/@example|\+974/);
    const decide = (decision: string): Promise<unknown> =>
      ADMIN_HANDLERS.decideReport(boss({ reportId: reportKey("cust", "trip", tripId), decision, note: "Nothing wrong" }));
    await decide("dismissed");
    await decide("dismissed");
    await expectCode(decide("resolved"), "failed-precondition", "already-decided");
    expect(await logged()).toEqual(["decide_report", "view_report"]);
  });

  it("an older trip report without a person finds the traveler", async () => {
    const tripId = await publish();
    await db().doc("reports/old").set({ reporterId: "cust", targetType: "trip", targetId: tripId, reason: "scam", status: "open", createdAt: Timestamp.now() });
    expect(await adminGetHandler(boss({ kind: "report", id: "old" }))).toMatchObject({ reported: { uid: "trav" } });
  });
});

describe("photo evidence (BLM-R-0021)", () => {
  it("a chat report keeps the photos after the account is deleted at once", async () => {
    const { id } = await agreed();
    const path = await chatPhoto(id);
    await reportContentHandler(call("trav", { targetType: "conversation", targetId: id, reason: "offensive", note: null }));
    const reportId = reportKey("trav", "conversation", id);
    // The trigger did not run yet: the deletion itself copies.
    await deleteMyAccountHandler(call("cust"));
    expect(await exists(path)).toBe(false);
    expect(await exists(`evidence/reports/${reportId}/p1.jpg`)).toBe(true);
    const page = await adminGetHandler(boss({ kind: "report", id: reportId }));
    const index = page.evidence.find((e: { photo: number | null }) => e.photo !== null).photo;
    const photo = await adminGetPhotoHandler(boss({ kind: "report", id: reportId, index }));
    expect(Buffer.from(photo.base64, "base64").subarray(0, 2).toString("hex")).toBe("ffd8");
    expect(await copyReportEvidence(reportId)).toBe(0);
  });

  it("a failed copy stops the deletion before the chat and the sign-in go", async () => {
    const { id } = await agreed();
    const path = await chatPhoto(id);
    await reportContentHandler(call("trav", { targetType: "conversation", targetId: id, reason: "offensive", note: null }));
    const save = vi.spyOn(images, "savePhoto").mockRejectedValueOnce(new Error("storage down"));
    await expect(deleteMyAccountHandler(call("cust"))).rejects.toThrow();
    save.mockRestore();
    expect(await exists(path)).toBe(true);
    await expect(adminAuth().getUser("cust")).resolves.toBeTruthy();
    await deleteMyAccountHandler(call("cust"));
    await expect(adminAuth().getUser("cust")).rejects.toThrow();
    expect(await exists(`evidence/reports/${reportKey("trav", "conversation", id)}/p1.jpg`)).toBe(true);
  });

  it("an order on hold keeps the photos; the job removes only finished order copies", async () => {
    const { id } = await agreed();
    await chatPhoto(id);
    await buy(id);
    const disputeId = await hold(id);
    expect(await copyDisputeEvidence(disputeId)).toBe(1);
    expect(await copyDisputeEvidence(disputeId)).toBe(0);
    const page = await adminGetHandler(boss({ kind: "problem", id: disputeId }));
    expect(page).toMatchObject({ orderStatus: "disputed", fromStatus: "item_purchased", agreedFeeQar: 15, customerSide: { note: "It is tea" }, travelerSide: null });
    await bucket().file("evidence/orders/gone/p.jpg").save(await realJpeg());
    await bucket().file(`evidence/orders/${id}/p.jpg`).save(await realJpeg());
    await db().doc(`order_secrets/${id}`).set({ savedEvidence: [] });
    expect(await runEvidenceCleanup(new Date(Date.now() + HOUR))).toBe(0);
    expect(await runEvidenceCleanup(new Date(Date.now() + 49 * HOUR))).toBe(1);
    expect(await exists(`evidence/orders/${id}/p.jpg`)).toBe(true);
    expect(await exists(`evidence/disputes/${disputeId}/p1.jpg`)).toBe(true);
  });

  it("a problem, then the account is deleted: the photos stay", async () => {
    const { id } = await agreed();
    const path = await chatPhoto(id);
    await buy(id);
    const disputeId = await hold(id);
    await deleteMyAccountHandler(call("cust"));
    expect(await exists(path)).toBe(false);
    expect(await exists(`evidence/disputes/${disputeId}/p1.jpg`)).toBe(true);
  });

  it("delivered, the account is deleted, then a problem: the photos are still there", async () => {
    const { id } = await agreed();
    const photo = await realJpeg(40, 40);
    const path = await chatPhoto(id, "p1", photo);
    await buy(id);
    await advanceOrderHandler(call("trav", { orderId: id, fromStatus: "item_purchased", toStatus: "ready_for_handover" }), at(3));
    const { code } = await createDeliveryCodeHandler(call("cust", { orderId: id }), at(4));
    await submitDeliveryCodeHandler(call("trav", { orderId: id, code }), at(4));
    await deleteMyAccountHandler(call("cust"));
    expect(await exists(path)).toBe(false);
    expect(await exists(`evidence/orders/${id}/p1.jpg`)).toBe(true);
    await openDisputeHandler(call("trav", { orderId: id, fromStatus: "delivered", reason: "other", note: "Not paid" }), at(5));
    const disputeId = String((await get(`orders/${id}`)).dispute.id);
    expect(await copyDisputeEvidence(disputeId)).toBe(1);
    const page = await adminGetHandler(boss({ kind: "problem", id: disputeId }));
    const index = page.evidence.find((e: { photo: number | null }) => e.photo !== null).photo;
    const shown = await adminGetPhotoHandler(boss({ kind: "problem", id: disputeId, index }));
    expect(shown.base64).toBe(photo.toString("base64"));
  });

  it("each index shows its own photo, for every kind", async () => {
    const [a, b, c, d] = await Promise.all([10, 20, 30, 40].map((w) => realJpeg(w, 10)));
    const { id } = await agreed();
    await buy(id);
    const disputeId = await hold(id);
    await chatPhoto(id, "a", a);
    await chatPhoto(id, "b", b);
    await bucket().file(requestPhotoPath(id)).save(c);
    await db().doc(`trip_requests/${id}`).update({ "item.imagePath": requestPhotoPath(id) });
    await bucket().file("users/cust/avatar.jpg").save(d);
    await db().doc("users/cust").update({ photoPath: "users/cust/avatar.jpg" });
    const messages = [{ text: "Hi" }, { photoPath: `chat_photos/${id}/a.jpg` }, { photoPath: `chat_photos/${id}/b.jpg` }];
    await db().doc(`disputes/${disputeId}/private/evidence`).set({ messages });
    await db().doc(`disputes/${disputeId}/private/evidence_at_deletion`).set({ messages: [...messages].reverse() });
    const cases: [object, Buffer][] = [
      [{ kind: "problem", id: disputeId, index: 1 }, a],
      [{ kind: "problem", id: disputeId, index: 2 }, b],
      [{ kind: "problem_at_deletion", id: disputeId, index: 0 }, b],
      [{ kind: "problem_at_deletion", id: disputeId, index: 1 }, a],
      [{ kind: "item", id }, c],
      [{ kind: "profile", id: "cust" }, d],
    ];
    for (const [input, photo] of cases) {
      expect([input, (await adminGetPhotoHandler(boss(input))).base64]).toEqual([input, photo.toString("base64")]);
    }
  });

  it("only photos named by a document of ours: never a path, an upload slot or another file", async () => {
    await bucket().file("request_uploads/cust/pending.jpg").save(await realJpeg());
    const evidence = [
      { photoPath: "request_uploads/cust/pending.jpg" },
      { photoPath: "chat_photos/../users/cust/avatar.jpg" },
      { photoPath: 5 },
      { text: "no photo" },
    ];
    await db().doc("reports/r").set({ reporterId: "cust", reportedUid: "trav", evidence, status: "open" });
    for (const index of [0, 1, 2, 3, 4]) {
      await expectCode(adminGetPhotoHandler(boss({ kind: "report", id: "r", index })), "not-found", "photo-not-found");
    }
    await db().doc("users/trav").update({ photoPath: "users/cust/avatar.jpg" });
    await expectCode(adminGetPhotoHandler(boss({ kind: "profile", id: "trav" })), "not-found", "photo-not-found");
    await expectCode(adminGetPhotoHandler(boss({ kind: "item", id: "missing" })), "not-found", "photo-not-found");
    await expectCode(adminGetPhotoHandler(boss({ kind: "report", id: "r" })), "invalid-argument", "invalid-index");
    await expectCode(adminGetPhotoHandler(boss({ kind: "report", id: "r", index: 0, path: "x" })), "invalid-argument", "invalid-path");
    expect(await logged()).toEqual([]);
  });
});

// ================================================================= reading

describe("reading", () => {
  it("private pages return nothing when the log cannot be written", async () => {
    vi.stubEnv("FUNCTIONS_EMULATOR", "true");
    const supportId = await help();
    const { id: requestId } = await agreed();
    await chatPhoto(requestId);
    await buy(requestId);
    const disputeId = await hold(requestId);
    await requestIdentityCheckHandler(call("cust"));
    await reportContentHandler(call("cust", { targetType: "user", targetId: "trav", reason: "scam", note: null }));
    const evidence = (await get(`disputes/${disputeId}/private/evidence`)).messages as { photoPath?: string | null }[];
    const index = evidence.findIndex((m) => m.photoPath);
    const real = db().collection.bind(db());
    vi.spyOn(db(), "collection").mockImplementation((name: string) => {
      if (name === "admin_audit_logs") throw new Error("log down");
      return real(name);
    });
    for (const [handler, data] of [
      [adminGetHandler, { kind: "support", id: supportId }],
      [adminGetHandler, { kind: "request", id: requestId }],
      [ADMIN_HANDLERS.adminRevealContact, { uid: "cust" }],
      [adminListHandler, { kind: "users", search: "cust@example.com" }],
      [adminListHandler, { kind: "users", search: "55500002" }],
      [adminGetHandler, { kind: "report", id: reportKey("cust", "user", "trav") }],
      [adminGetHandler, { kind: "problem", id: disputeId }],
      [adminGetHandler, { kind: "identity", id: "cust" }],
      [adminGetPhotoHandler, { kind: "problem", id: disputeId, index }],
    ] as [Handler, object][]) {
      await expect(handler(boss(data))).rejects.toThrow("log down");
    }
  });

  it("finds a person by email, phone, id or the start of the name; the log never has the address", async () => {
    const find = async (search: string): Promise<string[]> =>
      (await adminListHandler(boss({ kind: "users", search }))).rows.map((r: { id: string }) => r.id);
    expect(await find("cust@example.com")).toEqual(["cust"]);
    expect(await find("+974 5550 0002")).toEqual(["cust"]);
    expect(await find("55500002")).toEqual(["cust"]);
    expect(await find("trav")).toEqual(["trav"]);
    expect((await find("Name cust")).sort()).toEqual(["cust", "cust2"]);
    expect(await find("nobody@example.com")).toEqual([]);
    const log = JSON.stringify(await all("admin_audit_logs"));
    expect(log).toContain("search_by_email");
    expect(log).not.toMatch(/@example|5550/);
    const { email, phone } = await ADMIN_HANDLERS.adminRevealContact(boss({ uid: "cust" }));
    expect([email, phone]).toEqual(["cust@example.com", "+97455500002"]);
  });

  it("lists: pages of 25, filters, waiting work oldest first, no private fields", async () => {
    const batch = db().batch();
    for (let i = 0; i < 27; i++) {
      batch.set(db().doc(`reports/r${String(i).padStart(2, "0")}`), {
        reporterId: "cust", reportedUid: "trav", targetType: "trip", targetId: "t", reason: "scam", note: "SECRET",
        evidence: [{ text: "SECRET" }], status: i === 26 ? "resolved" : "open", createdAt: Timestamp.fromMillis(NOW.getTime() + i),
      });
    }
    await batch.commit();
    const first = await adminListHandler(boss({ kind: "reports", status: "open" }));
    expect(first.rows).toHaveLength(25);
    expect(first.rows[0].id).toBe("r00");
    expect(first.names).toEqual({ trav: "Name trav" });
    const second = await adminListHandler(boss({ kind: "reports", status: "open", cursor: first.next }));
    expect(second.rows.map((r: { id: string }) => r.id)).toEqual(["r25"]);
    expect(second.next).toBeNull();
    expect((await adminListHandler(boss({ kind: "reports" }))).rows[0].id).toBe("r26");
    expect((await adminListHandler(boss({ kind: "reports", from: NOW.getTime() + 25, to: NOW.getTime() + 26 }))).rows).toHaveLength(1);
    expect(JSON.stringify([first, second])).not.toMatch(/SECRET/);

    const { id } = await agreed();
    for (const filter of [{ status: "traveler_accepted" }, { userId: "cust" }, { userId: "trav", status: "travelerId" }, {}]) {
      const page = await adminListHandler(boss({ kind: "requests", ...filter }));
      expect(page.rows.map((r: { id: string }) => r.id)).toEqual([id]);
    }
    // An expired order has the request status "cancelled".
    await db().doc("trip_requests/e1").set({ status: "cancelled", orderStatus: "expired", createdAt: Timestamp.now() });
    await db().doc("trip_requests/e2").set({ status: "expired", orderStatus: null, createdAt: Timestamp.now() });
    const expired = await adminListHandler(boss({ kind: "requests", status: "expired" }));
    expect(expired.rows.map((r: { id: string }) => r.id).sort()).toEqual(["e1", "e2"]);
    await db().doc("trip_requests/c1").set({ status: "cancelled", orderStatus: "cancelled", createdAt: Timestamp.now() });
    const cancelled = await adminListHandler(boss({ kind: "requests", status: "cancelled" }));
    const ids = cancelled.rows.map((r: { id: string }) => r.id);
    expect(ids).toContain("c1");
    expect(ids).not.toContain("e1");
    // A whole page of the wrong kind is skipped: "nothing here" would be untrue.
    const late30 = db().batch();
    for (let i = 0; i < 30; i++) {
      late30.set(db().doc(`trip_requests/late${i}`), { status: "cancelled", orderStatus: "expired", createdAt: Timestamp.fromMillis(Date.now() + 1000 + i) });
    }
    await late30.commit();
    const page = await adminListHandler(boss({ kind: "requests", status: "cancelled" }));
    expect(page.rows.map((r: { id: string }) => r.id)).toContain("c1");
    await suspend("cust2");
    expect((await adminListHandler(boss({ kind: "users", status: "suspended" }))).rows).toMatchObject([{ id: "cust2", suspended: true }]);
    for (const kind of ["problems", "trips", "support", "identity", "log"]) {
      expect(await adminListHandler(boss({ kind }))).toHaveProperty("rows");
    }
  });

  it("no page holds a contact, a delivery code or a phone id", async () => {
    const { id, tripId } = await agreed();
    await db().doc(`order_secrets/${id}`).set({ codeHash: "HASHED" });
    await db().doc("push_devices/x").set({ uid: "cust", fid: "FIDFID" });
    await buy(id);
    const disputeId = await hold(id);
    const pages = [];
    for (const [kind, key] of [["request", id], ["trip", tripId], ["user", "cust"], ["problem", disputeId], ["settings", "public"]]) {
      pages.push(await adminGetHandler(boss({ kind, id: key })));
    }
    expect(JSON.stringify(pages)).not.toMatch(/@example|\+974|HASHED|FIDFID/);
    expect(pages[2]).toMatchObject({ facts: { requestsAsCustomer: 1, problemsOpenedByThem: 1, reports: 0 } });
    expect(await logged()).toEqual(["view_problem", "view_request"]);
    await expectCode(adminGetHandler(boss({ kind: "user", id: "missing" })), "not-found", "user-not-found");
  });
});

describe("the dashboard and the server agree", () => {
  /** "rows[].names.*": every field name, with ids and versions as "*". */
  const paths = (value: unknown, at = "", out = new Set<string>()): Set<string> => {
    if (Array.isArray(value)) for (const v of value) paths(v, `${at}[]`, out);
    else if (value !== null && typeof value === "object") {
      for (const [key, v] of Object.entries(value)) {
        const path = `${at}.${/(^|\.)(names|policyVersions)$/.test(at) ? "*" : key}`;
        out.add(path);
        paths(v, path, out);
      }
    }
    return out;
  };

  /**
   * test/fixtures/admin_contract.json holds the field names of every answer.
   * The Flutter tests check their test data and pages against the same file.
   * After a wanted change: UPDATE_CONTRACT=1.
   */
  it("field names", async () => {
    vi.stubEnv("FUNCTIONS_EMULATOR", "true");
    const { id, tripId } = await agreed();
    await chatPhoto(id);
    await buy(id);
    const disputeId = await hold(id);
    await addDisputeStatementHandler(call("trav", { orderId: id, disputeId, reason: "other", note: "It was coffee" }), at(5));
    await db().doc(`orders/${id}`).update({
      meetingPoint: { placeName: { ar: "أ", en: "A" }, address: null, note: null, meetAt: Timestamp.now() },
    });
    await db().doc("reviews/r1").set({ fromUid: "cust", toUid: "trav", toRole: "traveler", state: "published", scores: { overall: 1 }, publishedAt: Timestamp.now() });
    await requestIdentityCheckHandler(call("cust"));
    const supportId = await help();
    await reportContentHandler(call("cust", { targetType: "user", targetId: "trav", reason: "scam", note: null }));
    await db().doc(`reports/${reportKey("cust", "user", "trav")}`).update({ evidence: [{ text: "x", scores: { overall: 1 } }] });
    await ADMIN_HANDLERS.setSuspension(boss(SUSPEND));
    await db().doc("admin_accounts/cust2").set({ adminUid: "boss" });
    await reportContentHandler(call("cust", { targetType: "user", targetId: "cust2", reason: "scam", note: null }));

    await db().doc("safety_signals/trav").set({
      uid: "trav", status: "open", signals: [{ kind: "reported", count: 3, of: null }], openedAt: Timestamp.now(), lookedAt: null,
    });

    const contract: Record<string, string[]> = { overview: [...paths(await adminOverviewHandler(boss({ days: 7 }), NOW))].sort() };
    for (const kind of ["signals", "reports", "problems", "users", "trips", "requests", "support", "identity", "log"]) {
      const list = await adminListHandler(boss({ kind }));
      expect(list.rows.length).toBeGreaterThan(0);
      contract[`list/${kind}`] = [...paths(list)].sort();
    }
    for (const [kind, key] of Object.entries({
      report: reportKey("cust", "user", "trav"), problem: disputeId, request: id, support: supportId, identity: "cust", user: "trav", trip: tripId, settings: "public",
    })) {
      contract[`page/${kind}`] = [...paths(await adminGetHandler(boss({ kind, id: key })))].sort();
    }
    const file = join(__dirname, "../../test/fixtures/admin_contract.json");
    if (process.env.UPDATE_CONTRACT) writeFileSync(file, `${JSON.stringify(contract, null, 2)}\n`);
    expect(contract).toEqual(JSON.parse(readFileSync(file, "utf8")));
  });
});

describe("overview", () => {
  it("days are Qatar days; 90 days come in weeks", () => {
    // 21:30 UTC is 00:30 the next day in Doha.
    const late = Date.parse("2027-01-10T21:30:00Z");
    expect(new Date(qatarDayStart(late)).toISOString()).toBe("2027-01-10T21:00:00.000Z");
    expect(new Date(qatarDayStart(late - HOUR)).toISOString()).toBe("2027-01-09T21:00:00.000Z");
    expect(buckets(7, late)).toHaveLength(7);
    expect(buckets(30, late)).toHaveLength(30);
    const weeks = buckets(90, late);
    expect(weeks).toHaveLength(13);
    expect(weeks[12].to - weeks[12].from).toBe(7 * DAY);
    weeks.slice(1).forEach((w, i) => expect(w.from).toBe(weeks[i].to));
  });

  it("counts real data only, on the right side of midnight", async () => {
    const midnight = qatarDayStart(NOW.getTime());
    const user = (id: string, ms: number, more = {}): Promise<unknown> =>
      db().doc(`users/${id}`).set({ displayName: id, createdAt: Timestamp.fromMillis(ms), ...more });
    await user("before", midnight - 1);
    await user("after", midnight);
    await user("sample", midnight + 1, { isSample: true });
    const trip = (id: string, travelerId: string, daysAgo: number, isSample: boolean, status = "published"): Promise<unknown> =>
      db().doc(`trips/${id}`).set({ travelerId, isSample, status, createdAt: Timestamp.fromMillis(NOW.getTime() - daysAgo * DAY) });
    await trip("a", "trav", 1, false);
    await trip("b", "trav", 2, false, "completed");
    await trip("c", "cust", 29, false, "completed");
    await trip("d", "cust2", 31, false);
    await trip("e", "sample", 1, true);
    await db().doc("orders/o1").set({ status: "completed", closedAt: Timestamp.fromMillis(NOW.getTime() - DAY) });
    await db().doc("orders/o2").set({ status: "completed", closedAt: Timestamp.fromMillis(NOW.getTime() - 9 * DAY) });
    await help();
    const o = await adminOverviewHandler(boss({ days: 7 }), NOW);
    expect(o).toMatchObject({
      totalUsers: 5, activeTravelers: 2, openTrips: 2, newTrips: 2, completedOrders: 1, joinedByInvite: 0,
      waiting: { support: { count: 1 }, problems: { count: 0, oldestAt: null } },
    });
    expect(o.newUsers.map((d: { count: number }) => d.count)).toEqual([0, 0, 0, 0, 0, 1, 1]);
  });
});

// =========================================================== blocked words

describe("blocked words (D5)", () => {
  it.each([
    ["Two WHISKEY bottles", true],
    ["Whisky-glass", true],
    ["cigarettes", true],
    ["والسجائر", true],
    ["مُخَدِّرَات", true],
    ["للمخدرات", true],
    ["العاب نارية للعيد", true],
    ["Beer", true],
    ["Root beers", true],
    ["Beard oil", false],
    ["Winery poster", false],
    ["Tweed jacket", false],
    ["Ginger tea", false],
    ["خمرية اللون", false],
  ])("%s", (text, hit) => {
    expect(findWords([null, text], DEFAULT_WORDS.refuse).length > 0).toBe(hit);
  });

  it("refuse: request and trip are stopped, nothing is written", async () => {
    await expectCode(publish("I bring vodka"), "invalid-argument", "item-not-allowed");
    const tripId = await publish();
    for (const field of ["itemName", "description", "brand", "instructions"]) {
      await expectCode(ask(tripId, "cust", { [field]: "Some cocaine" }), "invalid-argument", "item-not-allowed");
    }
    await expectCode(
      updateTripHandler(call("trav", { tripId, ...tripInput("سجائر رخيصة") }), NOW),
      "invalid-argument",
      "item-not-allowed",
    );
    expect(await all("trip_requests")).toEqual([]);
    expect(await all("reports")).toEqual([]);
  });

  it("check: it goes through and makes one system report", async () => {
    const tripId = await publish("I also carry medicine");
    const id = await ask(tripId, "cust", { itemName: "Kitchen knife" });
    expect(await systemReports(id)).toMatchObject([{ reporterId: null, reportedUid: "cust", words: ["knife"], status: "open" }]);
    const [first] = await systemReports(tripId);
    expect(first).toMatchObject({ reportedUid: "trav", words: ["medicine"] });
    await ADMIN_HANDLERS.decideReport(boss({ reportId: first.id, decision: "dismissed", note: "Only vitamins" }));
    await updateTripHandler(call("trav", { tripId, ...tripInput("I also carry medicine") }), NOW);
    expect(await systemReports(tripId)).toMatchObject([{ status: "dismissed" }]);
    // Each new text has its own report: an edit never hides the one before.
    await updateTripHandler(call("trav", { tripId, ...tripInput("Medicine and a sword") }), NOW);
    await updateTripHandler(call("trav", { tripId, ...tripInput("A knife from home") }), NOW);
    await updateTripHandler(call("trav", { tripId, ...tripInput("Nothing special") }), NOW);
    const texts = (await systemReports(tripId)).map((r) => `${r.status}: ${r.evidence[0].text}`).sort();
    expect(texts).toEqual(["dismissed: I also carry medicine", "open: A knife from home", "open: Medicine and a sword"]);
  });

  it("the admin's list replaces the first one", async () => {
    await ADMIN_HANDLERS.updateBlockedWords(boss({ refuse: ["Perfume", "perfume "], check: [] }));
    expect((await get("moderation/words")).refuse).toEqual(["Perfume"]);
    const tripId = await publish("vodka is fine now");
    await expectCode(ask(tripId), "invalid-argument", "item-not-allowed");
  });
});

// ================================================================= support

describe("help requests", () => {
  it("question, answer, reply, close; the person never sees which admin", async () => {
    const supportId = await help();
    await ADMIN_HANDLERS.answerSupport(boss({ supportId, text: "Open your profile." }));
    expect(await get(`support_requests/${supportId}`)).toMatchObject({ status: "answered", messageCount: 2 });
    await replySupportHandler(call("cust", { supportId, text: "Thanks" }));
    expect((await get(`support_requests/${supportId}`)).status).toBe("waiting");
    const messages = (await db().collection(`support_requests/${supportId}/messages`).get()).docs.map((d) => d.data());
    const news = await all("notifications");
    expect(news).toMatchObject([{ uid: "cust", type: "support_reply", params: { supportId } }]);
    expect(JSON.stringify([messages, news, await get(`support_requests/${supportId}`)])).not.toMatch(/boss/);
    expect(JSON.stringify(news)).not.toMatch(/Open your profile/);
    await ADMIN_HANDLERS.closeSupport(boss({ supportId }));
    await expectCode(replySupportHandler(call("cust", { supportId, text: "One more" })), "failed-precondition", "support-closed");
  });

  it("limits and other people's things", async () => {
    const { id } = await agreed();
    await expectCode(help("cust2", { orderId: id }), "not-found", "order-not-found");
    await expectCode(help("cust2", { orderId: "missing" }), "not-found", "order-not-found");
    await expectCode(help("cust", { text: "short" }), "invalid-argument", "invalid-text");
    await expectCode(help("cust", { topic: "money" }), "invalid-argument", "invalid-topic");
    const supportId = await help("cust", { orderId: id });
    await expectCode(replySupportHandler(call("cust2", { supportId, text: "Hello" })), "not-found", "support-not-found");
    await help();
    await help();
    await expectCode(help(), "resource-exhausted", "support-open-limit");
    await db().doc(`support_requests/${supportId}`).update({ messageCount: 20 });
    await expectCode(replySupportHandler(call("cust", { supportId, text: "Hello" })), "resource-exhausted", "support-messages-limit");
    await ADMIN_HANDLERS.answerSupport(boss({ supportId, text: "We can still answer" }));
  });

  it("account deletion removes the questions", async () => {
    const supportId = await help();
    await deleteMyAccountHandler(call("cust"));
    expect(await get(`support_requests/${supportId}`)).toBeUndefined();
    expect((await db().collection(`support_requests/${supportId}/messages`).get()).size).toBe(0);
  });
});

// ================================================================ identity

describe("identity check (test version)", () => {
  const decide = (data: object): Promise<unknown> => ADMIN_HANDLERS.decideIdentityCheck(boss({ uid: "cust", ...data }));

  it("refused for everybody outside the emulator", async () => {
    vi.stubEnv("FUNCTIONS_EMULATOR", "");
    await expectCode(requestIdentityCheckHandler(call("cust")), "failed-precondition", "identity-unavailable");
    await expectCode(decide({ decision: "approve" }), "failed-precondition", "identity-unavailable");
  });

  it("ask, reject, ask again, approve, take back", async () => {
    vi.stubEnv("FUNCTIONS_EMULATOR", "true");
    await expectCode(decide({ decision: "approve" }), "failed-precondition", "already-decided");
    await requestIdentityCheckHandler(call("cust"));
    await requestIdentityCheckHandler(call("cust"));
    expect(await get("traveler_verifications/cust")).toMatchObject({ status: "pending" });
    await expectCode(decide({ decision: "reject" }), "invalid-argument", "invalid-reason");
    await decide({ decision: "reject", reason: "unclear", note: "Private words" });
    expect((await get("users/cust")).verificationLevel).toBe(1);
    expect(JSON.stringify(await get("traveler_verifications/cust"))).not.toMatch(/boss|Private|mock/);
    await requestIdentityCheckHandler(call("cust"));
    await decide({ decision: "approve" });
    expect((await get("users/cust")).verificationLevel).toBe(2);
    await expectCode(requestIdentityCheckHandler(call("cust"), new Date(Date.now() + 2 * DAY)), "already-exists", "already-verified");
    await decide({ decision: "revoke", reason: "no_match" });
    expect((await get("users/cust")).verificationLevel).toBe(1);
    expect((await all("notifications")).map((n) => n.type)).toEqual(["identity_result", "identity_result", "identity_result"]);
    await deleteMyAccountHandler(call("cust"));
    expect(await get("traveler_verifications/cust")).toBeUndefined();
  });

  it("Level 1 comes first, also when the phone was removed before the decision", async () => {
    vi.stubEnv("FUNCTIONS_EMULATOR", "true");
    await db().doc("users/cust2").update({ verificationLevel: 0 });
    await expectCode(requestIdentityCheckHandler(call("cust2")), "failed-precondition", "level1-first");
    await requestIdentityCheckHandler(call("cust"));
    await adminAuth().updateUser("cust", { phoneNumber: null });
    await expectCode(decide({ decision: "approve" }), "failed-precondition", "level1-first");
  });
});

// Kept: a counter offer still works for an active person after Phase 9's checks.
it("a normal request is not touched by the new checks", async () => {
  const id = await ask(await publish());
  const offerId = String((await get(`trip_requests/${id}`)).openOfferId);
  await makeOfferHandler(call("trav", { requestId: id, replacesOfferId: offerId, feeQar: 20 }), NOW);
  expect(await all("reports")).toEqual([]);
});
