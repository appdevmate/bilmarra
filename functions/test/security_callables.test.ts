/**
 * Phase 10: every callable x guest, wrong person, unknown extra key, wrong
 * type. A callable that is exported but not listed here fails the test.
 */
import { readFileSync } from "node:fs";
import { join } from "node:path";

import { GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { beforeAll, afterEach, beforeEach, describe, expect, it, vi } from "vitest";

import { ADMIN_HANDLERS } from "../src/admin";
import { DEFAULT_POLICY_VERSIONS } from "../src/config";
import { adminAuth, db } from "../src/firebase";
import * as index from "../src/index";
import { makeAdmin } from "./helpers/accounts";

const UUID = "11111111-2222-4333-8444-555555555555";
const request = { requestId: "r1" };
const order = { orderId: "r1" };

const soon = Date.now() + 5 * 3600_000;
const trip = {
  placeId: "villaggio", category: "malls", departureAt: soon, expectedReturnAt: soon + 3 * 3600_000, startAreaId: "doha",
  deliveryMethods: ["meetPublic"], capacity: { maxRequests: 3, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 },
  minServiceFeeQar: 10, notes: "Notes",
};

/** Input with every field the callable knows. */
const APP: Record<string, Record<string, unknown> | null> = {
  createProfile: {
    displayName: "Sara", city: "doha", bio: "Hello", preferredLanguage: "ar", ageConfirmed18: true,
    acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS, inviteCode: "ABCDEFGH",
  },
  updateProfile: { displayName: "Sara", city: "doha", bio: "Hello" },
  removeProfilePhoto: {},
  // These two never look at what the phone sends.
  refreshVerification: null,
  deleteMyAccount: null,
  setFavorite: { type: "traveler", targetId: "trav", saved: true },
  reportContent: { targetType: "conversation", targetId: "r1", reason: "scam", note: "Note" },
  publishTrip: trip,
  updateTrip: { tripId: "t1", ...trip },
  cancelTrip: { tripId: "t1" },
  completeTrip: { tripId: "t1" },
  createRequest: {
    tripId: "t1", itemName: "Perfume", description: "Blue", quantity: 1, estimatedPriceQar: 40, maxBudgetQar: 50, suggestedFeeQar: 15,
    productUrl: "https://example.com/a", brand: "B", altAllowed: true, deliveryMethod: "meetPublic", instructions: "Call first",
    allowedItemConfirmed: true,
  },
  makeOffer: { ...request, replacesOfferId: "o1", feeQar: 20, note: "Note" },
  acceptOffer: { ...request, offerId: "o1", feeQar: 15 },
  declineRequest: { ...request, reason: "other" },
  cancelRequest: request,
  markRequestSeen: request,
  sendMessage: { ...request, clientMessageId: UUID, kind: "text", text: "Hello" },
  markConversationRead: request,
  sharePhone: request,
  stopSharingPhone: request,
  blockUser: request,
  unblockUser: { blockId: "cust_trav" },
  setProfilePhoto: {},
  advanceOrder: { ...order, fromStatus: "traveler_accepted", toStatus: "item_purchased" },
  cancelOrder: { ...order, fromStatus: "traveler_accepted", reason: "changed_plans" },
  setMeetingPoint: { ...order, type: "place", placeId: "villaggio", note: "Gate 1", meetAt: soon },
  agreeMeetingPoint: { ...order, version: 1 },
  createDeliveryCode: order,
  submitDeliveryCode: { ...order, code: "123456" },
  confirmReceipt: { ...order, fromStatus: "delivered" },
  openDispute: { ...order, fromStatus: "item_purchased", reason: "wrong_item", note: "Tea" },
  withdrawDispute: { ...order, disputeId: "r1_2" },
  addDisputeStatement: { ...order, disputeId: "r1_2", reason: "other", note: "Tea" },
  submitReview: { ...order, scores: { communication: 5, reliability: 5, timeliness: 5, overall: 5 }, text: "Good" },
  registerDevice: { installationId: "abcdefghijklmnopqrstuv", platform: "android" },
  unregisterDevice: { installationId: "abcdefghijklmnopqrstuv" },
  getInviteCode: {},
  createSupportRequest: { topic: "other", text: "How do I change my name?", orderId: "r1" },
  replySupport: { supportId: "s1", text: "Thanks" },
  requestIdentityCheck: {},
};
const ADMIN: Record<keyof typeof ADMIN_HANDLERS, Record<string, unknown>> = {
  adminOverview: { days: 7 },
  adminList: { kind: "users", status: "suspended" },
  adminGet: { kind: "user", id: "cust" },
  adminGetPhoto: { kind: "report", id: "x", index: 0 },
  adminRevealContact: { uid: "cust" },
  decideReport: { reportId: "x", decision: "resolved", note: "Looked at it" },
  resolveDispute: { orderId: "r1", disputeId: "r1_2", result: "completed", note: "Both agree" },
  moderateReview: { reviewId: "x", hide: true, reason: "offensive" },
  setSuspension: { uid: "cust", suspended: true, reason: "scam", note: "Three reports" },
  clearProfileContent: { uid: "cust", field: "bio", reason: "offensive" },
  adminCancelTrip: { tripId: "t1", reason: "scam" },
  adminCancelRequest: { requestId: "r1", reason: "scam" },
  decideIdentityCheck: { uid: "cust", decision: "approve" },
  answerSupport: { supportId: "s1", text: "Hello" },
  closeSupport: { supportId: "s1" },
  updateBlockedWords: { refuse: ["drugs"], check: [] },
  updateSettings: { referralEnabled: false },
  removeRejoinBlock: { contact: "+97455512345", all: false, note: "New owner" },
  lookedAtSignal: { uid: "cust", note: "Looked at it" },
};
const ALL: Record<string, Record<string, unknown> | null> = { ...APP, ...ADMIN };

type Callable = { run: (r: CallableRequest<unknown>) => Promise<unknown>; __endpoint?: { callableTrigger?: object } };
const exported = index as unknown as Record<string, Callable>;
let person = 0;
/** A new person each time, so that no daily limit hides an answer. */
const run = (name: string, uid: string | null, data: unknown): Promise<unknown> =>
  exported[name].run({
    data,
    auth: uid && { uid, token: { auth_time: Math.floor(Date.now() / 1000), ...(name in ADMIN ? { admin: true } : {}) } },
  } as unknown as CallableRequest<unknown>);
const answer = (p: Promise<unknown>): Promise<string> =>
  p.then(
    () => "ok",
    (e: { code?: string; message?: string }) => e.code ?? `crash: ${e.message}`,
  );

describe("the list", () => {
  it("has every callable that is exported", () => {
    const names = Object.keys(exported).filter((n) => exported[n]?.__endpoint?.callableTrigger);
    expect(names.sort()).toEqual(Object.keys(ALL).sort());
  });

  it("App Check is on for all of them outside the emulator", () => {
    const code = readFileSync(join(__dirname, "../src/index.ts"), "utf8");
    expect(code).toMatch(/const callableOptions: CallableOptions = \{\s*enforceAppCheck: !isEmulator\(\),\s*\};/);
    // Every other set of options starts from that one.
    for (const [, body] of code.matchAll(/const (?:\w+): CallableOptions = \{([^}]*)\}/g)) {
      expect(body).toMatch(/enforceAppCheck: !isEmulator\(\)|\.\.\.callableOptions/);
      expect(body.match(/enforceAppCheck/g) ?? []).toHaveLength(body.includes("...callableOptions") ? 0 : 1);
    }
    for (const [, options] of code.matchAll(/\bonCall\((\w+),/g)) {
      expect(["callableOptions", "codeOptions", "idOptions", "options"]).toContain(options);
    }
  });

  it("every callable that needs a secret has it", () => {
    const code = readFileSync(join(__dirname, "../src/index.ts"), "utf8");
    const withId = [...code.matchAll(/export const (\w+) = (?:onCall\(idOptions|adminCall\("\w+", idOptions)/g)].map((m) => m[1]);
    expect(withId.sort()).toEqual([
      "createProfile", "createRequest", "deleteMyAccount", "publishTrip", "refreshVerification", "removeRejoinBlock", "reportContent",
      "setSuspension",
    ]);
  });
});

describe("guest and bad input", () => {
  beforeEach(async () => {
    if (!(await adminAuth().getUser("boss").catch(() => null))) await makeAdmin("boss");
  });
  afterEach(() => {
    vi.unstubAllEnvs();
  });
  const who = (name: string): string => (name in ADMIN ? "boss" : `p${person++}`);

  it.each(Object.keys(ALL))("%s", async (name) => {
    vi.stubEnv("FUNCTIONS_EMULATOR", "true"); // the test identity check
    const data = ALL[name];
    expect(await answer(run(name, null, data ?? {})), "guest").toBe("unauthenticated");
    if (data === null) return;
    // The list itself holds valid input, or the checks below would prove nothing.
    const valid = await answer(run(name, who(name), data));
    expect(valid).not.toBe("invalid-argument");
    expect(valid).not.toMatch(/^crash/);
    for (const bad of ["text", 5, ["a"]]) expect(await answer(run(name, who(name), bad)), `input ${JSON.stringify(bad)}`).toBe("invalid-argument");
    for (const extra of ["role", "uid2", "status2", "__proto__x"]) {
      expect(await answer(run(name, who(name), { ...data, [extra]: "admin" })), `extra ${extra}`).toBe("invalid-argument");
    }
    for (const key of Object.keys(data)) {
      const wrong = [{ $ne: null }, ["x", "y"], typeof data[key] === "string" ? 7 : "x", "a/b/../c"];
      // A text field may hold any words, also ones that look like a path.
      const free = ["displayName", "bio", "note", "notes", "text", "itemName", "description", "brand", "instructions", "inviteCode"];
      for (const value of wrong.slice(0, free.includes(key) ? 3 : 4)) {
        // An invite code that is not a code is ignored on purpose (ADR 0011).
        if (key === "inviteCode") continue;
        expect(await answer(run(name, who(name), { ...data, [key]: value })), `${key} = ${JSON.stringify(value)}`).toBe("invalid-argument");
      }
    }
  });
});

describe("the wrong person", () => {
  const PEOPLE = { trav: "+97455500001", cust: "+97455500002", stranger: "+97455500003" };
  const both = { customerId: "cust", travelerId: "trav", participantIds: ["cust", "trav"], requestId: "r1", tripId: "t1" };
  const DOCS: Record<string, Record<string, unknown>> = {
    "trips/t1": {
      travelerId: "trav", status: "published", departureAt: Timestamp.fromMillis(Date.now() + 3600_000),
      expectedReturnAt: Timestamp.fromMillis(Date.now() + 7200_000), acceptedRequests: 0,
    },
    "trip_requests/r1": { ...both, status: "negotiating", openOfferId: "o1", openOfferBy: "customer", currentFeeQar: 15, item: { name: "Perfume" } },
    "trip_requests/r1/offers/o1": { byUid: "cust", feeQar: 15, status: "open" },
    "conversations/r1": { ...both, state: "open", unread: { cust: 0, trav: 0 }, phoneShared: { cust: false, trav: false } },
    "orders/r1": {
      ...both, status: "completed", version: 2, meetingVersion: 1, closedAt: Timestamp.now(),
      dispute: { id: "r1_2", byRole: "customer", statements: {} },
    },
    "disputes/r1_2": { ...both, orderId: "r1", openedBy: "cust", status: "open" },
    "support_requests/s1": { uid: "cust", status: "open" },
    "blocks/cust_trav": { uid: "cust", blockedUid: "trav" },
  };
  const snapshot = async (): Promise<string> =>
    JSON.stringify(await Promise.all(Object.keys(DOCS).map(async (p) => (await db().doc(p).get()).data() ?? null)));

  // Other test files leave people with the same phone numbers behind.
  beforeAll(async () => {
    const { users } = await adminAuth().listUsers();
    if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
  });

  beforeEach(async () => {
    for (const [uid, phoneNumber] of Object.entries(PEOPLE)) {
      if (!(await adminAuth().getUser(uid).catch(() => null))) await adminAuth().createUser({ uid, phoneNumber });
      await db().doc(`users/${uid}`).set({ displayName: uid, verificationLevel: 1 });
      await db().doc(`user_private/${uid}`).set({ preferredLanguage: "en" });
    }
    await db().doc("places/villaggio").set({
      name: { ar: "فيلاجيو", en: "Villaggio" }, category: "malls", areaId: "al_rayyan",
      areaName: { ar: "الريان", en: "Al Rayyan" }, point: new GeoPoint(25.26, 51.44),
    });
    for (const [path, data] of Object.entries(DOCS)) await db().doc(path).set(data);
  });

  /** Every callable that names something with an owner. The others act on the caller only. */
  const NAMED = Object.keys(APP).filter((n) =>
    ["requestId", "orderId", "tripId", "disputeId", "supportId", "blockId"].some((k) => k in (APP[n] ?? {})),
  );
  // A request to someone else's trip is the point of the app; help may be asked by anyone,
  // and an order number that is not theirs is refused there.
  const OPEN = ["createRequest"];

  it.each(NAMED.filter((n) => !OPEN.includes(n)))("%s", async (name) => {
    const before = await snapshot();
    const code = await answer(run(name, "stranger", APP[name]));
    expect(["permission-denied", "not-found", "failed-precondition"], code).toContain(code);
    expect(await snapshot()).toBe(before);
    // Something that does not exist gives the same answer: nobody can find out what exists.
    const missing = JSON.parse(JSON.stringify(APP[name]).replaceAll("r1", "zz").replaceAll('"t1"', '"zz"').replaceAll('"s1"', '"zz"')) as object;
    if (JSON.stringify(missing) !== JSON.stringify(APP[name])) expect(await answer(run(name, "stranger", missing))).toBe(code);
  });

  it("a report about a chat of other people is refused", async () => {
    expect(await answer(run("reportContent", "stranger", APP.reportContent))).toMatch(/permission-denied|not-found/);
  });
});
