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
import { adminAuth, bucket, db } from "../src/firebase";
import * as images from "../src/images";
import {
  createProfileHandler,
  refreshVerificationHandler,
  removeProfilePhotoHandler,
  updateProfileHandler,
} from "../src/profile";
import { runRejoinCleanup } from "../src/rejoin";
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

/** An account with every kind of identity the server can know. */
async function importBad(uid = "bad"): Promise<void> {
  await adminAuth().importUsers([{ uid, email: EMAIL, emailVerified: true, phoneNumber: PHONE, providerData: [google] }]);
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

describe("coming back after a suspension (D3)", () => {
  it("phone, email and Google are each refused for 12 months, then allowed", async () => {
    await importBad();
    await profile("bad");
    await suspension("bad", true);
    expect(await blocks()).toHaveLength(3);
    expect(JSON.stringify(await blocks())).not.toMatch(/55500001|example|google-123/);
    await deleteMyAccountHandler(call("bad"));
    const left = await blocks();
    expect(left).toHaveLength(3);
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
    // They can ask the admin, also without a profile.
    expect(await codeOf(createSupportRequestHandler(call("samePhone", { topic: "other", text: "I bought this number" })))).toBe("ok");
    // One day before the end, and at the end.
    expect((await runRejoinCleanup(new Date(Date.now() + 364 * DAY))).removed).toBe(0);
    expect(await codeOf(profile("samePhone"))).toBe(BLOCKED);
    expect((await runRejoinCleanup(new Date(Date.now() + 366 * DAY))).removed).toBe(3);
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
    expect(await blocks()).toHaveLength(4);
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
    const remove = (contact: string): Promise<unknown> =>
      ADMIN_HANDLERS.removeRejoinBlock(boss({ contact, note: "The number has a new owner" }));
    // While the account exists, the suspension itself decides.
    expect(await codeOf(remove(PHONE))).toBe("failed-precondition/account-exists");
    await deleteMyAccountHandler(call("bad"));
    expect(await codeOf(remove("+97466600000"))).toBe("not-found/block-not-found");
    // Typed as people write it: spaces, Arabic digits, without +974.
    expect(await remove("٥٥٥٠ ٠٠٠١")).toEqual({ removed: true });
    expect(await codeOf(remove(PHONE))).toBe("not-found/block-not-found");
    expect(await blocks()).toHaveLength(2);
    await adminAuth().createUser({ uid: "owner", phoneNumber: PHONE });
    expect(await codeOf(profile("owner"))).toBe("ok");
    const log = (await db().collection("admin_audit_logs").where("action", "==", "remove_rejoin_block").get()).docs;
    expect(log).toHaveLength(1);
    expect(JSON.stringify(log[0].data())).not.toMatch(/5550/);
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
    for (let i = 0; i < max; i++) await codeOf(change({ bio: `Bio number ${"abcdefghijklmnopqrstuvwxyz"[i]}` }));
    expect(await codeOf(change({ bio: "One more" }))).toMatch(/^resource-exhausted/);
  });

  it("removes the photo: the profile first, then the file; again is fine", async () => {
    const file = bucket().file("users/sara/avatar.jpg");
    await file.save(await realJpeg(), { contentType: "image/jpeg" });
    await db().doc("users/sara").update({ photoPath: "users/sara/avatar.jpg" });
    vi.spyOn(images, "deletePhoto").mockRejectedValueOnce(new Error("storage down"));
    expect(await codeOf(removeProfilePhotoHandler(call("sara")))).not.toBe("ok");
    expect((await get()).photoPath).toBeNull();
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
      const code = readFileSync(join(folder, f), "utf8");
      expect(code, f).not.toMatch(/String\((e|err|error|reason)\)|console\.|(error|err)\.(message|stack)/);
    }
  });
});
