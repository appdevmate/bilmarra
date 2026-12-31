/* eslint-disable @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-assignment -- Firestore test data is untyped. */
/**
 * Phase 10, decision D2: who comes on the "To check" page. Firestore and
 * Auth emulators.
 */
import { DocumentData, Timestamp } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import { beforeEach, describe, expect, it, vi } from "vitest";

import { setSuspensionHandler } from "../src/admin_actions";
import { adminGetHandler, adminListHandler, adminOverviewHandler } from "../src/admin_read";
import { adminAuth, db } from "../src/firebase";
import { updateProfileHandler } from "../src/profile";
import { countingRefusals, countSafety, dayKey, deleteSignals, lookedAtSignalHandler, runSafetySignals } from "../src/signals";
import { makeAdmin, suspend } from "./helpers/accounts";

const DAY = 24 * 3600_000;
const NOW = new Date("2027-01-31T01:00:00Z");
const ago = (days: number): Timestamp => Timestamp.fromMillis(NOW.getTime() - days * DAY);
const later = (days: number): Date => new Date(NOW.getTime() + days * DAY);
const get = async (path: string): Promise<any> => (await db().doc(path).get()).data(); // eslint-disable-line @typescript-eslint/no-explicit-any
const boss = (data: unknown): CallableRequest<unknown> =>
  ({ data, auth: { uid: "boss", token: { admin: true, auth_time: Math.floor(Date.now() / 1000) } } }) as unknown as CallableRequest<unknown>;

/** p1..p6 have a confirmed phone, fake1..fake6 have none. */
beforeEach(async () => {
  await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-bilmarra/databases/(default)/documents`,
    { method: "DELETE" },
  );
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
  for (let i = 1; i <= 6; i++) {
    await adminAuth().createUser({ uid: `p${i}`, phoneNumber: `+9745550000${i}` });
    await adminAuth().createUser({ uid: `fake${i}`, email: `fake${i}@example.com` });
  }
  await makeAdmin("boss");
  await db().doc("users/x").set({ displayName: "Xavi" });
});

const report = (n: number, by: string | null, days = 1): Promise<unknown> =>
  db().doc(`reports/r${n}`).set({ reportedUid: "x", reporterId: by, status: "open", createdAt: ago(days) });
const block = (by: string, days = 1): Promise<unknown> =>
  db().doc(`blocks/${by}_x`).set({ uid: by, blockedUid: "x", createdAt: ago(days) });
const order = (n: number, more: DocumentData, days = 1): Promise<unknown> =>
  db().doc(`orders/o${n}`).set({ customerId: "x", travelerId: `p${n}`, status: "completed", closeReason: null, closedAt: ago(days), ...more });
const kinds = async (uid = "x"): Promise<string[]> => {
  const doc = await get(`safety_signals/${uid}`);
  return doc?.status === "open" ? (doc.signals as { kind: string }[]).map((s) => s.kind) : [];
};

describe("the limits", () => {
  it("3 different people with a confirmed phone reported the person", async () => {
    await report(1, "p1");
    await report(2, "p1"); // the same person twice counts once
    await report(3, "p2");
    await report(4, "fake1");
    await report(5, null); // the word list
    await report(6, "p3", 31); // too old
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual([]);
    await report(7, "p4", 29);
    await runSafetySignals(NOW);
    expect(await get("safety_signals/x")).toMatchObject({ status: "open", signals: [{ kind: "reported", count: 3, of: null }] });
  });

  it("5 different people blocked the person", async () => {
    for (const by of ["p1", "p2", "p3", "p4", "fake1", "fake2"]) await block(by);
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual([]);
    await block("p5");
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual(["blocked"]);
  });

  it("2 people opened a problem against the person, in any role", async () => {
    const problem = (n: number, more: DocumentData): Promise<unknown> => db().doc(`disputes/d${n}`).set({ createdAt: ago(2), ...more });
    await problem(1, { customerId: "x", travelerId: "p1", openedBy: "x" }); // opened by the person
    await problem(2, { customerId: "x", travelerId: "p1", openedBy: "p1" });
    await problem(3, { customerId: "x", travelerId: "p2", openedBy: null }); // by the system
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual([]);
    await problem(4, { customerId: "p2", travelerId: "x", openedBy: "p2" });
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual(["problems"]);
  });

  it("5 orders cancelled by the person, and more than half", async () => {
    const cancelled = { status: "cancelled", closeReason: "by_customer" };
    for (let i = 1; i <= 4; i++) await order(i, cancelled);
    await order(5, { status: "cancelled", closeReason: "by_traveler" });
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual([]);
    await order(6, cancelled);
    await runSafetySignals(NOW);
    expect(await get("safety_signals/x")).toMatchObject({ signals: [{ kind: "cancelled", count: 5, of: 6 }] });
    // Five more good orders: exactly half is not "more than half".
    for (let i = 7; i <= 10; i++) await order(i, { travelerId: `t${i}` });
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual([]);
  });

  it("5 completed orders with one person, and more than half: both people", async () => {
    await db().doc("users/p1").set({ displayName: "Pat" });
    for (let i = 1; i <= 4; i++) await order(i, { travelerId: "p1" });
    await runSafetySignals(NOW);
    expect(await kinds("x")).toEqual([]);
    await order(5, { travelerId: "p1" });
    await runSafetySignals(NOW);
    expect(await kinds("x")).toEqual(["same_person"]);
    expect(await kinds("p1")).toEqual(["same_person"]);
    for (let i = 6; i <= 10; i++) await order(i, { travelerId: `t${i}` });
    await runSafetySignals(NOW);
    expect(await kinds("x")).toEqual([]);
    expect(await kinds("p1")).toEqual(["same_person"]);
  });

  it("10 refused texts or wrong codes in 7 days", async () => {
    for (let i = 0; i < 9; i++) await countSafety("x", "refusedTexts", new Date(NOW.getTime() - (i % 3) * DAY));
    for (let i = 0; i < 9; i++) await countSafety("x", "wrongCodes", NOW);
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual([]);
    await countSafety("x", "wrongCodes", NOW);
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual(["wrong_codes"]);
    await countSafety("x", "refusedTexts", NOW);
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual(["refused_texts", "wrong_codes"]);
    // Seven days later nothing counts, and the old days are removed.
    await countSafety("x", "refusedTexts", later(8));
    await runSafetySignals(later(8));
    expect(await kinds()).toEqual([]);
    expect((await get("safety_counts/x")).refusedTexts).toEqual({ [dayKey(later(8).getTime())]: 1 });
  });
});

describe("the 7 days", () => {
  it.each([[6, ["refused_texts"]], [7, []]])("10 refused texts %i days ago: %j", async (days, expected) => {
    for (let i = 0; i < 10; i++) await countSafety("x", "refusedTexts", later(-days));
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual(expected);
  });
});

describe("counters", () => {
  const call = (uid: string | null): CallableRequest<unknown> => ({ data: {}, auth: uid ? { uid } : undefined }) as never;
  const fails = (message: string): ((r: CallableRequest<unknown>) => Promise<never>) => countingRefusals(() => Promise.reject(new HttpsError("invalid-argument", message)));

  it("a refused text is counted without the text, and the answer stays the same", async () => {
    for (const message of ["contact-info", "item-not-allowed", "text-not-allowed", "invalid-feeQar"]) {
      await expect(fails(message)(call("x"))).rejects.toMatchObject({ code: "invalid-argument", message });
    }
    await expect(fails("contact-info")(call(null))).rejects.toMatchObject({ message: "contact-info" });
    const doc = await get("safety_counts/x");
    expect(Object.values(doc.refusedTexts as object)).toEqual([3]);
    expect(Object.keys(doc as object).sort()).toEqual(["refusedTexts", "updatedAt"]);
  });

  it("contact details in a name or bio count, through the real check; a bio that is too long does not", async () => {
    const change = (bio: string): Promise<unknown> =>
      countingRefusals(updateProfileHandler)({ data: { displayName: "Xavi", city: "doha", bio }, auth: { uid: "x" } } as never);
    await expect(change("call 55512345")).rejects.toMatchObject({ message: "contact-info" });
    await expect(change("a ".repeat(2000) + "b")).rejects.toMatchObject({ message: "invalid-bio" });
    expect(Object.values((await get("safety_counts/x")).refusedTexts as object)).toEqual([1]);
  });

  it("stops at 50 a day, and a broken counter changes nothing", async () => {
    await db().doc("safety_counts/x").set({ refusedTexts: { [dayKey(Date.now())]: 50 }, updatedAt: ago(0) });
    await expect(fails("contact-info")(call("x"))).rejects.toMatchObject({ message: "contact-info" });
    expect(Object.values((await get("safety_counts/x")).refusedTexts as object)).toEqual([50]);
    const broken = vi.spyOn(db(), "runTransaction").mockRejectedValue(new Error("down"));
    await expect(fails("contact-info")(call("x"))).rejects.toMatchObject({ message: "contact-info" });
    broken.mockRestore();
  });
});

describe("the list", () => {
  const reported = async (): Promise<void> => {
    for (let i = 1; i <= 3; i++) await report(i, `p${i}`, 5);
    await runSafetySignals(NOW);
  };

  it("is on the overview, in the list and on the person's page", async () => {
    await reported();
    expect((await adminOverviewHandler(boss({ days: 7 }), NOW)).waiting.signals).toEqual({ count: 1, oldestAt: NOW.getTime() });
    const list = await adminListHandler(boss({ kind: "signals", status: "open" }), NOW);
    expect(list.rows).toEqual([
      { id: "x", at: NOW.getTime(), uid: "x", status: "open", signals: [{ kind: "reported", count: 3, of: null }], lookedAt: null },
    ]);
    expect(list.names).toEqual({ x: "Xavi" });
    expect((await adminGetHandler(boss({ kind: "user", id: "x" }), NOW)).signals).toEqual([{ kind: "reported", count: 3, of: null }]);
    // Another day keeps the first date.
    await runSafetySignals(later(1));
    expect((await get("safety_signals/x")).openedAt).toEqual(Timestamp.fromDate(NOW));
  });

  it("the admin's own app account is hidden", async () => {
    await db().doc("admin_accounts/x").set({ adminUid: "boss" });
    await reported();
    const list = await adminListHandler(boss({ kind: "signals" }), NOW);
    expect(list.rows).toEqual([{ id: null, own: true, at: NOW.getTime() }]);
    await expect(lookedAtSignalHandler(boss({ uid: "x", note: "It is me" }), NOW)).rejects.toMatchObject({ message: "own-content" });
  });

  it("Looked at hides the person until new events pass the limit", async () => {
    await reported();
    await expect(lookedAtSignalHandler(boss({ uid: "x" }), NOW)).rejects.toMatchObject({ message: "invalid-note" });
    await lookedAtSignalHandler(boss({ uid: "x", note: "Three friends of one person" }), NOW);
    await db().doc("safety_signals/x").update({ lookedAt: Timestamp.fromDate(NOW) });
    // The admin still sees why, and when it was looked at.
    expect(await adminGetHandler(boss({ kind: "user", id: "x" }), NOW)).toMatchObject({
      signalStatus: "looked", lookedAt: NOW.getTime(), signals: [{ kind: "reported", count: 3, of: null }],
    });
    await runSafetySignals(later(1));
    expect(await get("safety_signals/x")).toMatchObject({ status: "looked" });
    for (let i = 4; i <= 5; i++) await report(i, `p${i}`, -1);
    await runSafetySignals(later(2));
    expect(await kinds()).toEqual([]);
    await report(6, "p6", -1);
    await runSafetySignals(later(2));
    expect(await kinds()).toEqual(["reported"]);
    expect(JSON.stringify(await get("safety_signals/x"))).not.toContain("friends");
  });

  it("goes when the time is over, and the Looked at mark after 30 days", async () => {
    await reported();
    await runSafetySignals(later(26));
    expect(await get("safety_signals/x")).toBeUndefined();
    await db().doc("safety_signals/x").set({ uid: "x", status: "looked", signals: [], openedAt: ago(1), lookedAt: ago(0) });
    await runSafetySignals(later(29));
    expect(await get("safety_signals/x")).toBeDefined();
    await runSafetySignals(later(31));
    expect(await get("safety_signals/x")).toBeUndefined();
  });

  it("a suspended or deleted person is not on it, and nothing else about anybody changes", async () => {
    await reported();
    const before = await get("users/x");
    await setSuspensionHandler(boss({ uid: "x", suspended: true, reason: "scam", note: "Three reports" }), NOW);
    expect(await get("safety_signals/x")).toMatchObject({ status: "looked" });
    await deleteSignals("x");
    await runSafetySignals(NOW);
    expect(await get("safety_signals/x")).toBeUndefined();
    await suspend("x", false);
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual(["reported"]);
    expect(await get("users/x")).toEqual(before);
    await db().doc("users/x").delete();
    await runSafetySignals(NOW);
    expect(await kinds()).toEqual([]);
  });

  it("a report that is open for more than 90 days is marked", async () => {
    const real = (days: number): Timestamp => Timestamp.fromMillis(Date.now() - days * DAY);
    await db().doc("reports/old").set({ targetType: "user", targetId: "x", reportedUid: "x", reporterId: "p1", status: "open", createdAt: real(91) });
    await db().doc("reports/new").set({ targetType: "user", targetId: "x", reportedUid: "x", reporterId: "p1", status: "open", createdAt: real(89) });
    const { rows } = await adminListHandler(boss({ kind: "reports", status: "open" }));
    expect((rows as { id: string; late: boolean }[]).map((r) => [r.id, r.late])).toEqual([["old", true], ["new", false]]);
  });
});
