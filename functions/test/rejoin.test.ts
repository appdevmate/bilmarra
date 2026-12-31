/* eslint-disable @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-assignment,
   @typescript-eslint/no-unsafe-call --
   Firestore test data is untyped. */
/**
 * Phase 10, decision D3: a suspended person who deletes the account cannot
 * come back with the same phone, email, Google or Apple account for 12
 * months. And the profile callables that came in the same phase.
 */
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";

import { GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

import { deleteMyAccountHandler } from "../src/account";
import { ADMIN_HANDLERS } from "../src/admin";
import { adminGetHandler, adminListHandler } from "../src/admin_read";
import { DEFAULT_POLICY_VERSIONS, RATE_LIMITS } from "../src/config";
import { reportContentHandler, reportId } from "../src/discovery";
import { errorCode } from "../src/errors";
import * as firebase from "../src/firebase";
import { adminAuth, bucket, db } from "../src/firebase";
import {
  createProfileHandler,
  refreshVerificationHandler,
  removeProfilePhotoHandler,
  updateProfileHandler,
} from "../src/profile";
import { refuseRejoin, runRejoinCleanup } from "../src/rejoin";
import { createRequestHandler, requestPhotoPath } from "../src/requests";
import { createSupportRequestHandler } from "../src/support";
import { publishTripHandler } from "../src/trips";
import { makeAdmin } from "./helpers/accounts";
import { realJpeg } from "./helpers/images";

const DAY = 24 * 3600_000;
const PHONE = "+97455500001";
const EMAIL = "bad@example.com";

const call = (uid: string, data: unknown = {}, token: object = {}): CallableRequest<unknown> =>
  ({ data, auth: { uid, token: { auth_time: Math.floor(Date.now() / 1000), ...token } } }) as unknown as CallableRequest<unknown>;
const boss = (data: unknown): CallableRequest<unknown> => call("boss", data, { admin: true });
const codeOf = (p: Promise<unknown>): Promise<string> =>
  p.then(
    () => "ok",
    (e: { code?: string; message?: string }) => `${e.code}/${e.message}`,
  );
const BLOCKED = "permission-denied/account-blocked";
const profile = (uid: string): Promise<unknown> =>
  createProfileHandler(
    call(uid, {
      displayName: "Someone", city: "doha", bio: null, preferredLanguage: "en", ageConfirmed18: true,
      acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
    }),
  );
const suspension = (uid: string, suspended: boolean): Promise<unknown> =>
  ADMIN_HANDLERS.setSuspension(boss({ uid, suspended, reason: "scam", note: "Because of this" }));
const blocks = async (): Promise<FirebaseFirestore.DocumentData[]> =>
  (await db().collection("rejoin_blocks").get()).docs.map((d) => ({ id: d.id, ...d.data() }));
const google = { providerId: "google.com", uid: "google-123", email: EMAIL };
const apple = { providerId: "apple.com", uid: "apple-456" };

/** An account with every kind of identity the server can know. */
async function importBad(uid = "bad"): Promise<void> {
  await adminAuth().importUsers([{ uid, email: EMAIL, emailVerified: true, phoneNumber: PHONE, providerData: [google, apple] }]);
}
const trip = (): object => ({
  placeId: "villaggio", category: "malls", departureAt: Date.now() + 2 * 3600_000, expectedReturnAt: Date.now() + 30 * 3600_000,
  startAreaId: "doha", deliveryMethods: ["meetPublic"],
  capacity: { maxRequests: 3, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 }, minServiceFeeQar: 10, notes: null,
});
const item = (tripId: string): object => ({
  tripId, itemName: "Perfume", description: null, quantity: 1, estimatedPriceQar: 40, maxBudgetQar: 50, suggestedFeeQar: 15,
  productUrl: null, brand: null, altAllowed: true, deliveryMethod: "meetPublic", instructions: null, allowedItemConfirmed: true,
});

beforeEach(async () => {
  await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-bilmarra/databases/(default)/documents`,
    { method: "DELETE" },
  );
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
  await makeAdmin("boss");
  await db().doc("places/villaggio").set({
    name: { ar: "فيلاجيو", en: "Villaggio" }, category: "malls", areaId: "al_rayyan", areaName: { ar: "الريان", en: "Al Rayyan" },
    point: new GeoPoint(25.26, 51.44),
  });
});
afterEach(() => {
  vi.restoreAllMocks();
});

const removeBlock = (contact: string, all: boolean): Promise<unknown> =>
  ADMIN_HANDLERS.removeRejoinBlock(boss({ contact, all, note: "The number has a new owner" }));

describe("coming back after a suspension (D3)", () => {
  it("phone, email, Google and Apple are each refused for 12 months, then allowed", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    expect(await blocks()).toHaveLength(4);
    expect(JSON.stringify(await blocks())).not.toMatch(/55500001|example|google-123|apple-456/);
    await deleteMyAccountHandler(call("bad"));
    const left = await blocks();
    expect(left).toHaveLength(4);
    for (const b of left) {
      expect(b.uid).toBeNull();
      expect(Math.round((b.until.toMillis() - Date.now()) / DAY)).toBe(365);
    }
    await adminAuth().createUser({ uid: "samePhone", phoneNumber: PHONE });
    await adminAuth().createUser({ uid: "sameEmail", email: EMAIL, emailVerified: true });
    expect(await codeOf(profile("samePhone"))).toBe(BLOCKED);
    expect(await codeOf(profile("sameEmail"))).toBe(BLOCKED);
    await adminAuth().deleteUser("sameEmail");
    await adminAuth().importUsers([{ uid: "sameGoogle", providerData: [{ ...google, email: "new@example.com" }] }]);
    expect(await codeOf(profile("sameGoogle"))).toBe(BLOCKED);
    await adminAuth().importUsers([{ uid: "sameApple", providerData: [apple] }]);
    expect(await codeOf(profile("sameApple"))).toBe(BLOCKED);
    // They can ask the admin, also without a profile.
    expect(await codeOf(createSupportRequestHandler(call("samePhone", { topic: "other", text: "I bought this number" })))).toBe("ok");
    expect(await codeOf(createSupportRequestHandler(call("samePhone", { topic: "other", text: "And one more question" })))).toBe(
      "resource-exhausted/support-open-limit",
    );
    // One day before the end, and at the end.
    expect((await runRejoinCleanup(new Date(Date.now() + 364 * DAY))).removed).toBe(0);
    expect(await codeOf(profile("samePhone"))).toBe(BLOCKED);
    expect((await runRejoinCleanup(new Date(Date.now() + 366 * DAY))).removed).toBe(4);
    expect(await codeOf(profile("samePhone"))).toBe("ok");
  });

  it("a block that ended does not wait for the daily job", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await deleteMyAccountHandler(call("bad"));
    const all = await db().collection("rejoin_blocks").get();
    for (const d of all.docs) await d.ref.update({ until: Timestamp.fromMillis(Date.now() - 1000) });
    await adminAuth().createUser({ uid: "again", phoneNumber: PHONE });
    expect(await codeOf(profile("again"))).toBe("ok");
  });

  it("somebody else, and an email that was never confirmed, are not blocked", async () => {
    await adminAuth().createUser({ uid: "bad", email: EMAIL, emailVerified: false, phoneNumber: PHONE });
    await profile("bad");
    await suspension("bad", true);
    expect(await blocks()).toHaveLength(1);
    await deleteMyAccountHandler(call("bad"));
    await adminAuth().createUser({ uid: "owner", email: EMAIL, emailVerified: true, phoneNumber: "+97455500009" });
    expect(await codeOf(profile("owner"))).toBe("ok");
  });

  it("an unconfirmed email of a blocked person does not stop the profile, confirming it does", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await deleteMyAccountHandler(call("bad"));
    await adminAuth().createUser({ uid: "new", email: EMAIL, emailVerified: false, phoneNumber: "+97455500009" });
    expect(await codeOf(profile("new"))).toBe("ok");
    await adminAuth().updateUser("new", { emailVerified: true });
    expect(await codeOf(refreshVerificationHandler(call("new")))).toBe(BLOCKED);
  });

  it("the phone added later: no new level, no trip, no request", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await deleteMyAccountHandler(call("bad"));
    await adminAuth().createUser({ uid: "trav", phoneNumber: "+97455500005" });
    await profile("trav");
    const { tripId } = await publishTripHandler(call("trav", trip()));
    await adminAuth().createUser({ uid: "late", email: "late@example.com", emailVerified: true });
    await profile("late");
    await adminAuth().updateUser("late", { phoneNumber: PHONE });
    expect(await codeOf(refreshVerificationHandler(call("late")))).toBe(BLOCKED);
    expect(await codeOf(publishTripHandler(call("late", trip())))).toBe(BLOCKED);
    expect(await codeOf(createRequestHandler(call("late", item(tripId))))).toBe(BLOCKED);
    expect((await db().doc("users/late").get()).get("verificationLevel")).toBe(0);
  });

  it("a phone changed or removed while suspended: the old and the new one are blocked", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await adminAuth().updateUser("bad", { phoneNumber: "+97455500077" });
    await deleteMyAccountHandler(call("bad"));
    expect(await blocks()).toHaveLength(5);
    await adminAuth().createUser({ uid: "old", phoneNumber: PHONE });
    await adminAuth().createUser({ uid: "new", phoneNumber: "+97455500077" });
    expect(await codeOf(profile("old"))).toBe(BLOCKED);
    expect(await codeOf(profile("new"))).toBe(BLOCKED);
  });

  it("the person themselves gets the normal suspension answer, not this one", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    expect(await codeOf(publishTripHandler(call("bad", trip())))).toBe("permission-denied/account-suspended");
    expect(await codeOf(refreshVerificationHandler(call("bad")))).toBe("ok");
  });

  it("lifting the suspension takes the blocks away; a normal deletion makes none", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await suspension("bad", false);
    expect(await blocks()).toEqual([]);
    await deleteMyAccountHandler(call("bad"));
    expect(await blocks()).toEqual([]);
    await adminAuth().createUser({ uid: "again", phoneNumber: PHONE });
    expect(await codeOf(profile("again"))).toBe("ok");
  });

  it("the sign-in was removed in another way: the daily job starts the 12 months", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    expect((await runRejoinCleanup()).started).toBe(0);
    await adminAuth().deleteUser("bad");
    expect((await runRejoinCleanup()).started).toBe(1);
    for (const b of await blocks()) expect(b).toMatchObject({ uid: null, until: expect.any(Timestamp) });
    expect((await runRejoinCleanup()).started).toBe(0);
  });

  it("the admin takes a block away with a note; the log never holds the number", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    const remove = (contact: string): Promise<unknown> => removeBlock(contact, false);
    // While the account exists, the suspension itself decides.
    expect(await codeOf(remove(PHONE))).toBe("failed-precondition/account-exists");
    await deleteMyAccountHandler(call("bad"));
    expect(await codeOf(remove("+97466600000"))).toBe("not-found/block-not-found");
    // Typed as people write it: spaces, Arabic digits, without +974.
    expect(await remove("٥٥٥٠ ٠٠٠١")).toEqual({ removed: true });
    expect(await codeOf(remove(PHONE))).toBe("not-found/block-not-found");
    expect(await blocks()).toHaveLength(3);
    await adminAuth().createUser({ uid: "owner", phoneNumber: PHONE });
    expect(await codeOf(profile("owner"))).toBe("ok");
    const log = (await db().collection("admin_audit_logs").where("action", "==", "remove_rejoin_block").get()).docs;
    expect(log).toHaveLength(1);
    expect(JSON.stringify(log[0].data())).not.toMatch(/5550/);
  });

  it("a wrong suspension: one step frees phone, email, Google and Apple, of this person only", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await deleteMyAccountHandler(call("bad"));
    await adminAuth().createUser({ uid: "bad2", phoneNumber: "+97455500044" });
    await profile("bad2");
    await suspension("bad2", true);
    await deleteMyAccountHandler(call("bad2"));
    expect(await removeBlock(EMAIL, true)).toEqual({ removed: true });
    expect(await blocks()).toHaveLength(1);
    await importBad("back");
    expect(await codeOf(profile("back"))).toBe("ok");
  });

  it("a number the suspended account no longer uses can be freed for its new owner", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await adminAuth().updateUser("bad", { phoneNumber: "+97455500077" });
    await adminAuth().createUser({ uid: "owner", phoneNumber: PHONE });
    expect(await codeOf(profile("owner"))).toBe(BLOCKED);
    expect(await removeBlock(PHONE, false)).toEqual({ removed: true });
    expect(await codeOf(profile("owner"))).toBe("ok");
    // What the account still uses stays blocked.
    expect(await codeOf(removeBlock(EMAIL, false))).toBe("failed-precondition/account-exists");
  });

  it("a deletion that stopped half way does not lock the admin out", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await db().doc("users/bad").delete();
    expect(await removeBlock(PHONE, false)).toEqual({ removed: true });
  });

  it("a second suspended person with the same number does not take over the block", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await adminAuth().updateUser("bad", { phoneNumber: "+97455500077" });
    await adminAuth().createUser({ uid: "bad2", email: "bad2@example.com" });
    await profile("bad2");
    await adminAuth().updateUser("bad2", { phoneNumber: PHONE });
    await suspension("bad2", true);
    await suspension("bad2", false);
    await adminAuth().deleteUser("bad2");
    await adminAuth().createUser({ uid: "again", phoneNumber: PHONE });
    expect(await codeOf(profile("again"))).toBe(BLOCKED);
  });

  /** The first person is gone; `day` later a second one gets the same number and is suspended. */
  async function secondPerson(day: number): Promise<void> {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    await deleteMyAccountHandler(call("bad"));
    await adminAuth().createUser({ uid: "bad2", email: "bad2@example.com" });
    await profile("bad2");
    for (const b of await blocks()) {
      await db().doc(`rejoin_blocks/${b.id}`).update({ until: Timestamp.fromMillis(Date.now() + day * 24 * 3600_000) });
    }
    await adminAuth().updateUser("bad2", { phoneNumber: PHONE });
    await suspension("bad2", true);
  }

  it.each([["ends in one week", 7], ["ended yesterday", -1]])("an old block that %s: the 12 months start again", async (_name, day) => {
    await secondPerson(day);
    await deleteMyAccountHandler(call("bad2"));
    await adminAuth().createUser({ uid: "again", phoneNumber: PHONE });
    expect(await codeOf(refuseRejoin(await adminAuth().getUser("again"), new Date(Date.now() + 300 * 24 * 3600_000)))).toBe(BLOCKED);
  });

  it("lifting the second suspension puts the old block back, with its old end", async () => {
    await secondPerson(7);
    await suspension("bad2", false);
    await adminAuth().deleteUser("bad2");
    await adminAuth().createUser({ uid: "again", phoneNumber: PHONE });
    const again = await adminAuth().getUser("again");
    expect(await codeOf(refuseRejoin(again))).toBe(BLOCKED);
    expect(await codeOf(refuseRejoin(again, new Date(Date.now() + 8 * 24 * 3600_000)))).toBe("ok");
    expect((await blocks()).every((b) => typeof b.group === "string" && (b.prior ?? null) === null)).toBe(true);
  });

  it("the admin frees the first person: the block the second one took over does not come back", async () => {
    await secondPerson(7);
    await removeBlock(EMAIL, true);
    await suspension("bad2", false);
    expect(await blocks()).toEqual([]);
  });

  it("Firebase does not answer: no suspension and no deletion without the blocks", async () => {
    await importBad();
    await profile("bad");
    const getUser = adminAuth().getUser.bind(adminAuth());
    const spy = vi.spyOn(adminAuth(), "getUser").mockImplementation((uid) =>
      uid === "bad" ? Promise.reject(Object.assign(new Error("down"), { code: "auth/internal-error" })) : getUser(uid),
    );
    expect(await codeOf(suspension("bad", true))).toBe("auth/internal-error/down");
    expect((await db().doc("account_status/bad").get()).get("suspended") ?? false).toBe(false);
    spy.mockRestore();
    await suspension("bad", true);
    vi.spyOn(adminAuth(), "getUser").mockRejectedValue(Object.assign(new Error("down"), { code: "auth/internal-error" }));
    expect(await codeOf(deleteMyAccountHandler(call("bad")))).toBe("auth/internal-error/down");
    expect((await db().doc("users/bad").get()).exists).toBe(true);
  });

  it("support without a profile: only with a confirmed phone or email, never after a deletion", async () => {
    const ask = (uid: string): Promise<string> =>
      codeOf(createSupportRequestHandler(call(uid, { topic: "other", text: "I need some help please" })));
    await adminAuth().createUser({ uid: "throwaway", email: "x@example.com", emailVerified: false });
    expect(await ask("throwaway")).toBe("failed-precondition/confirm-contact-first");
    expect(await ask("deleted")).toBe("unauthenticated/sign-in-required");
  });
});

describe("updateProfile and removeProfilePhoto", () => {
  beforeEach(async () => {
    await adminAuth().createUser({ uid: "sara", email: "sara@example.com", emailVerified: true });
    await profile("sara");
  });
  const get = async (): Promise<FirebaseFirestore.DocumentData> => (await db().doc("users/sara").get()).data()!;
  const change = (data: object): Promise<unknown> =>
    updateProfileHandler(call("sara", { displayName: "Sara", city: "doha", bio: null, ...data }));

  it("changes name, area and bio, and nothing else", async () => {
    const before = await get();
    await change({ displayName: "  Sara   Ahmed ", city: "al_khor", bio: "I like tea" });
    const after = await get();
    expect(after).toMatchObject({ displayName: "Sara Ahmed", city: "al_khor", bio: "I like tea" });
    expect({ ...after, displayName: 0, city: 0, bio: 0, updatedAt: 0 }).toEqual({ ...before, displayName: 0, city: 0, bio: 0, updatedAt: 0 });
  });

  it("the same again writes nothing, so nothing is rewritten elsewhere", async () => {
    await change({ bio: "I like tea" });
    const first = (await get()).updatedAt as Timestamp;
    await change({ bio: "I like tea" });
    expect(((await get()).updatedAt as Timestamp).isEqual(first)).toBe(true);
  });

  it("refuses contact details, links, handles and blocked words, in the name too", async () => {
    await ADMIN_HANDLERS.updateBlockedWords(boss({ refuse: ["badword"], check: [] }));
    for (const text of ["call 55512345", "٥٥٥١٢٣٤٥", "a@b.com", "www.shop.qa", "insta @sara_qa"]) {
      expect(await codeOf(change({ bio: text })), text).toMatch(/^invalid-argument/);
    }
    expect(await codeOf(change({ bio: "a badword here" }))).toBe("invalid-argument/text-not-allowed");
    expect(await codeOf(change({ displayName: "Badword" }))).toBe("invalid-argument/text-not-allowed");
    // The first profile has the same check.
    await adminAuth().createUser({ uid: "two", email: "two@example.com", emailVerified: true });
    const input = {
      displayName: "Badword", city: "doha", bio: null, preferredLanguage: "en", ageConfirmed18: true,
      acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
    };
    expect(await codeOf(createProfileHandler(call("two", input)))).toBe("invalid-argument/text-not-allowed");
    expect(await get()).toMatchObject({ displayName: "Someone", bio: null });
  });

  it("a suspended person changes nothing, and there is a daily limit", async () => {
    await suspension("sara", true);
    expect(await codeOf(change({}))).toBe("permission-denied/account-suspended");
    expect(await codeOf(removeProfilePhotoHandler(call("sara")))).toBe("permission-denied/account-suspended");
    await suspension("sara", false);
    const max = RATE_LIMITS.updateProfile.max;
    for (let i = 1; i < max; i++) {
      // The refused try above counted too.
      expect(await codeOf(change({ bio: `Bio number ${"abcdefghijklmnopqrstuvwxyz"[i]}` }))).toBe("ok");
    }
    expect(await codeOf(change({ bio: "One more" }))).toMatch(/^resource-exhausted/);
  });

  it("removes the photo: the profile first, then the file; again is fine", async () => {
    const file = bucket().file("users/sara/avatar.jpg");
    await file.save(await realJpeg(), { contentType: "image/jpeg" });
    await db().doc("users/sara").update({ photoPath: "users/sara/avatar.jpg" });
    const broken = { file: () => ({ delete: () => Promise.reject(new Error("storage down")) }) };
    const spy = vi.spyOn(firebase, "bucket").mockReturnValueOnce(broken as unknown as ReturnType<typeof bucket>);
    expect(await codeOf(removeProfilePhotoHandler(call("sara")))).not.toBe("ok");
    expect((await get()).photoPath).toBeNull();
    spy.mockRestore();
    // The second try removes the file that was left.
    await removeProfilePhotoHandler(call("sara"));
    expect((await file.exists())[0]).toBe(false);
  });
});

describe("evidence, report ids and logs", () => {
  const both = { customerId: "cust", travelerId: "trav", participantIds: ["cust", "trav"] };
  beforeEach(async () => {
    for (const [uid, phoneNumber] of Object.entries({ trav: "+97455500001", cust: "+97455500002" })) {
      await adminAuth().createUser({ uid, phoneNumber });
      await profile(uid);
    }
  });

  it("the item photo is part of a chat report and survives the account (BLM-T-0100)", async () => {
    const path = requestPhotoPath("r1");
    await bucket().file(path).save(await realJpeg(), { contentType: "image/jpeg" });
    await db().doc("trip_requests/r1").set({
      ...both, status: "rejected", item: { name: "Perfume", imagePath: path }, createdAt: Timestamp.now(), updatedAt: Timestamp.now(),
    });
    await db().doc("conversations/r1").set({ ...both, requestId: "r1", state: "open", unread: {}, phoneShared: {}, createdAt: Timestamp.now() });
    await db().doc("conversations/r1/messages/m1").set({ senderId: "cust", kind: "text", text: "Hi", createdAt: Timestamp.now() });
    await reportContentHandler(call("trav", { targetType: "conversation", targetId: "r1", reason: "prohibited_item", note: null }));
    const id = reportId("trav", "conversation", "r1");
    await deleteMyAccountHandler(call("cust"));
    expect((await bucket().file(path).exists())[0]).toBe(false);
    const page = await adminGetHandler(boss({ kind: "report", id }));
    const photo = page.evidence.find((e: { kind: string }) => e.kind === "item") as { photo: number };
    const shown = (await ADMIN_HANDLERS.adminGetPhoto(boss({ kind: "report", id, index: photo.photo }))) as { base64: string };
    expect(Buffer.from(shown.base64, "base64").subarray(0, 2).toString("hex")).toBe("ffd8");
  });

  it("a report id names nobody, one stays one, and a reporting admin account never sees the rows (BLM-T-0102)", async () => {
    const report = (): Promise<unknown> =>
      reportContentHandler(call("cust", { targetType: "user", targetId: "trav", reason: "scam", note: null }));
    await report();
    expect(await codeOf(report())).toMatch(/already-reported$/);
    const all = await db().collection("reports").get();
    expect(all.docs.map((d) => d.id)).toEqual([reportId("cust", "user", "trav")]);
    expect(all.docs[0].id).toMatch(/^[0-9a-f]{40}$/);
    // "cust" is the app account of a second admin, who must not learn what happens with the report.
    await makeAdmin("boss2");
    await db().doc("admin_accounts/cust").set({ adminUid: "boss2" });
    await adminGetHandler(boss({ kind: "report", id: all.docs[0].id }));
    await ADMIN_HANDLERS.decideReport(boss({ reportId: all.docs[0].id, decision: "dismissed", note: "Nothing wrong" }));
    const seen = await adminListHandler(call("boss2", { kind: "log" }, { admin: true }));
    expect(seen.rows.filter((r: { own?: boolean }) => !r.own)).toEqual([]);
    expect((await adminListHandler(boss({ kind: "log" }))).rows).toHaveLength(2);
  });

  it("logs hold a code or a type, never the text of an error", () => {
    expect(errorCode(Object.assign(new Error("users/sara a@b.com"), { code: 5 }))).toBe("5");
    expect(errorCode(new TypeError("a@b.com"))).toBe("TypeError");
    expect(errorCode("a@b.com")).toBe("unknown");
    const folder = join(__dirname, "../src");
    for (const f of readdirSync(folder, { recursive: true, encoding: "utf8" }).filter((n) => n.endsWith(".ts") && !n.includes("sample"))) {
      // Allowed: comparing our own refusal codes, nothing is written.
      const code = readFileSync(join(folder, f), "utf8").replace("REFUSED.includes(error.message)", "");
      expect(code, f).not.toMatch(/String\((e|err|error|reason)\)|console\.|(error|err)\.(message|stack)/);
    }
  });
});
