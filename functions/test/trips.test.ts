/* eslint-disable @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-return --
   Firestore test data is untyped. */
/**
 * Phase 4: publishTrip, updateTrip, cancelTrip, completeTrip, the scheduled
 * trip job, the guest copy, the profile sync and account-deletion cleanup.
 * Runs against the Firestore and Auth emulators.
 */
import { GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { afterAll, beforeEach, describe, expect, it } from "vitest";

import { deleteMyAccountHandler } from "../src/account";
import { TRIP_LIMITS } from "../src/config";
import { adminAuth, db } from "../src/firebase";
import { buildPublicTrip, ceilHour, floorHour } from "../src/public_trip";
import {
  cancelTripHandler,
  completeTripHandler,
  deleteTravelerData,
  lifecycleMove,
  parseTripInput,
  publishTripHandler,
  runTripLifecycle,
  syncPublicTrip,
  syncTravelerTrips,
  updateTripHandler,
} from "../src/trips";
import { hasContactOrLink } from "../src/validation";

const HOUR = 3600_000;
const DAY = 24 * HOUR;
const NOW = new Date("2027-01-10T09:00:00Z");

function call(uid: string | null, data: unknown = {}): CallableRequest<unknown> {
  return {
    data,
    auth: uid ? { uid, token: { auth_time: Math.floor(Date.now() / 1000) } } : undefined,
  } as unknown as CallableRequest<unknown>;
}

function input(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    placeId: "villaggio",
    category: "malls",
    departureAt: NOW.getTime() + 2 * HOUR,
    expectedReturnAt: NOW.getTime() + 4 * HOUR,
    startAreaId: "doha",
    deliveryMethods: ["meetPublic", "deliverToCustomer"],
    capacity: { maxRequests: 3, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 },
    minServiceFeeQar: 15,
    notes: "Main entrance works best.",
    ...overrides,
  };
}

const profile = {
  displayName: "Alice",
  photoPath: null,
  city: "doha",
  bio: null,
  verificationLevel: 1,
  ratingAvg: 4.5,
  ratingCount: 2,
  completedOrders: 0,
  isSuspended: false,
};

async function clearAll(): Promise<void> {
  const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  if (!host) throw new Error("Run with the Firebase emulators (FIRESTORE_EMULATOR_HOST missing)");
  await fetch(`http://${host}/emulator/v1/projects/${projectId}/databases/(default)/documents`, {
    method: "DELETE",
  });
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
}

async function expectCode(promise: Promise<unknown>, code: string, message?: string): Promise<void> {
  await expect(promise).rejects.toMatchObject(message ? { code, message } : { code });
}

async function publish(uid = "alice", overrides: Record<string, unknown> = {}): Promise<string> {
  const { tripId } = await publishTripHandler(call(uid, input(overrides)), NOW);
  return tripId;
}

async function tripStatus(id: string): Promise<string> {
  return (await db().doc(`trips/${id}`).get()).get("status") as string;
}

beforeEach(async () => {
  await clearAll();
  await adminAuth().createUser({ uid: "alice", email: "alice@example.com", phoneNumber: "+97455512345" });
  await adminAuth().createUser({ uid: "bob", email: "bob@example.com", phoneNumber: "+97455599999" });
  await adminAuth().createUser({ uid: "nophone", email: "np@example.com" });
  await db().doc("users/alice").set(profile);
  await db().doc("users/bob").set({ ...profile, displayName: "Bob" });
  await db().doc("users/nophone").set({ ...profile, displayName: "No Phone" });
  await db().doc("places/villaggio").set({
    name: { ar: "فيلاجيو", en: "Villaggio Mall" },
    category: "malls",
    areaId: "al_rayyan",
    areaName: { ar: "الريان", en: "Al Rayyan" },
    point: new GeoPoint(25.26, 51.44),
    isSample: true,
  });
});

afterAll(async () => {
  await clearAll();
});

describe("trip input", () => {
  it("accepts valid input and cleans it", () => {
    const parsed = parseTripInput(input({ deliveryMethods: ["meetPublic", "meetPublic"], notes: "  hi  " }), NOW);
    expect(parsed.deliveryMethods).toEqual(["meetPublic"]);
    expect(parsed.notes).toBe("hi");
    expect(parsed.departureAt.getTime()).toBe(NOW.getTime() + 2 * HOUR);
  });

  it.each(["status", "travelerId", "travelerSummary", "isSample", "createdAt", "acceptedRequests", "updatedAt"])(
    "refuses the server-only key %s",
    (key) => {
      expect(() => parseTripInput(input({ [key]: "x" }), NOW)).toThrow(`invalid-${key}`);
    },
  );

  it("refuses international trips while the flag is off (BLM-T-0042)", () => {
    expect(() => parseTripInput(input({ isInternational: true }), NOW)).toThrow("international-disabled");
    expect(parseTripInput(input({ isInternational: false }), NOW).placeId).toBe("villaggio");
  });

  it.each([
    ["past departure", { departureAt: NOW.getTime() - HOUR }, "invalid-departureAt"],
    ["departure over 30 days ahead", { departureAt: NOW.getTime() + 31 * DAY, expectedReturnAt: NOW.getTime() + 31 * DAY + HOUR }, "invalid-departureAt"],
    ["return before departure", { expectedReturnAt: NOW.getTime() + HOUR }, "invalid-expectedReturnAt"],
    ["return equal to departure", { expectedReturnAt: NOW.getTime() + 2 * HOUR }, "invalid-expectedReturnAt"],
    ["trip longer than 7 days", { expectedReturnAt: NOW.getTime() + 2 * HOUR + 7 * DAY + 1 }, "invalid-expectedReturnAt"],
    ["time as text", { departureAt: "2027-01-10" }, "invalid-departureAt"],
    ["unknown category", { category: "weapons" }, "invalid-category"],
    ["area outside Qatar", { startAreaId: "dubai" }, "invalid-startAreaId"],
    ["no delivery method", { deliveryMethods: [] }, "invalid-deliveryMethods"],
    ["unknown delivery method", { deliveryMethods: ["drone"] }, "invalid-deliveryMethods"],
    ["0 requests", { capacity: { maxRequests: 0, smallItemsOnly: false, noFragile: false } }, "invalid-maxRequests"],
    ["11 requests", { capacity: { maxRequests: 11, smallItemsOnly: false, noFragile: false } }, "invalid-maxRequests"],
    ["51 kg", { capacity: { maxRequests: 1, smallItemsOnly: false, noFragile: false, maxWeightKg: 51 } }, "invalid-maxWeightKg"],
    ["extra capacity key", { capacity: { maxRequests: 1, smallItemsOnly: false, noFragile: false, x: 1 } }, "invalid-capacity"],
    ["fee 1001", { minServiceFeeQar: 1001 }, "invalid-minServiceFeeQar"],
    ["negative fee", { minServiceFeeQar: -1 }, "invalid-minServiceFeeQar"],
    ["fee with decimals", { minServiceFeeQar: 10.5 }, "invalid-minServiceFeeQar"],
    ["notes over 300", { notes: "a".repeat(301) }, "invalid-notes"],
    ["bad place id", { placeId: "../x" }, "invalid-placeId"],
  ])("refuses %s", (_name, overrides, message) => {
    expect(() => parseTripInput(input(overrides), NOW)).toThrow(message);
  });

  it("accepts the limits themselves", () => {
    const parsed = parseTripInput(
      input({
        departureAt: NOW.getTime() + TRIP_LIMITS.maxDaysAhead * DAY,
        expectedReturnAt: NOW.getTime() + TRIP_LIMITS.maxDaysAhead * DAY + TRIP_LIMITS.maxTripDays * DAY,
        capacity: { maxRequests: 10, smallItemsOnly: false, noFragile: false, maxWeightKg: 50 },
        minServiceFeeQar: 1000,
        notes: "a".repeat(300),
      }),
      NOW,
    );
    expect(parsed.capacity.maxRequests).toBe(10);
    expect(parseTripInput(input({ minServiceFeeQar: 0, notes: null }), NOW).notes).toBeNull();
  });

  it.each([
    "Call 5551 2345",
    "mail me a@b.co",
    "https://example.com",
    "see www.shop.qa",
    "wa.me/97455512345",
    "follow @sara_shop",
    "WhatsApp me",
    "كلمني واتساب",
    "insta: sara",
    "سناب sara",
  ])("refuses contact details or links in notes: %s", (text) => {
    expect(hasContactOrLink(text)).toBe(true);
    expect(() => parseTripInput(input({ notes: text }), NOW)).toThrow("contact-info");
  });

  it.each(["Small bags only, please.", "اللقاء عند المدخل الرئيسي.", "Back by 5, max 3 items"])(
    "allows normal notes: %s",
    (text) => {
      expect(hasContactOrLink(text)).toBe(false);
    },
  );
});

describe("publishTrip", () => {
  it("publishes a trip with server-written fields", async () => {
    const id = await publish();
    const trip = (await db().doc(`trips/${id}`).get()).data()!;
    expect(trip.status).toBe("published");
    expect(trip.travelerId).toBe("alice");
    expect(trip.travelerSummary).toEqual({
      displayName: "Alice",
      isTrustedTraveler: false,
      photoPath: null,
      ratingAvg: 4.5,
      ratingCount: 2,
      verificationLevel: 1,
    });
    expect(trip.category).toBe("malls");
    expect(trip.destination.category).toBe("malls");
    expect(trip.destination.name.en).toBe("Villaggio Mall");
    expect(trip.startArea).toEqual({ id: "doha", name: { ar: "الدوحة", en: "Doha" } });
    expect(trip.acceptedRequests).toBe(0);
    expect(trip.isSample).toBe(false);
    expect(trip.isInternational).toBe(false);
    expect((trip.departureAt as Timestamp).toMillis()).toBe(NOW.getTime() + 2 * HOUR);
    const audit = await db().collection("audit_log").where("tripId", "==", id).get();
    expect(audit.docs.map((d) => d.data())).toMatchObject([
      { type: "trip_status", from: null, to: "published", actor: "owner" },
    ]);
    // No personal data in the audit entry.
    expect(Object.keys(audit.docs[0].data()).sort()).toEqual(["actor", "at", "from", "to", "tripId", "type"]);
  });

  it("needs sign-in, a profile and a phone on the Auth account", async () => {
    await expectCode(publishTripHandler(call(null, input()), NOW), "unauthenticated");
    await expectCode(publishTripHandler(call("nophone", input()), NOW), "failed-precondition", "phone-required");
    await adminAuth().createUser({ uid: "noprofile", phoneNumber: "+97455500000" });
    await expectCode(publishTripHandler(call("noprofile", input()), NOW), "failed-precondition", "profile-required");
  });

  it("refuses a suspended user", async () => {
    await db().doc("users/alice").update({ isSuspended: true });
    await expectCode(publishTripHandler(call("alice", input()), NOW), "permission-denied", "account-suspended");
  });

  it("refuses a place that does not exist", async () => {
    await expectCode(publishTripHandler(call("alice", input({ placeId: "nowhere" })), NOW), "not-found", "place-not-found");
  });

  it(`allows at most ${TRIP_LIMITS.maxOpenTrips} open trips`, async () => {
    for (let i = 0; i < TRIP_LIMITS.maxOpenTrips; i++) await publish();
    await expectCode(publishTripHandler(call("alice", input()), NOW), "resource-exhausted", "open-trips-limit");
    // Bob is not affected.
    await publish("bob");
  });

  it("two publishes at the same time cannot pass the cap", async () => {
    for (let i = 0; i < TRIP_LIMITS.maxOpenTrips - 1; i++) await publish();
    const results = await Promise.allSettled([publish(), publish(), publish()]);
    expect(results.filter((r) => r.status === "fulfilled")).toHaveLength(1);
    const open = await db().collection("trips").where("travelerId", "==", "alice").get();
    expect(open.size).toBe(TRIP_LIMITS.maxOpenTrips);
  });

  it("a cancelled trip frees a slot", async () => {
    const ids: string[] = [];
    for (let i = 0; i < TRIP_LIMITS.maxOpenTrips; i++) ids.push(await publish());
    await cancelTripHandler(call("alice", { tripId: ids[0] }), NOW);
    await publish();
  });

  it("is rate limited to 10 a day", async () => {
    await db().doc("rate_limits/alice").set({
      publishTrip: { count: 10, startedAt: Timestamp.fromDate(new Date(NOW.getTime() - HOUR)) },
    });
    await expectCode(publishTripHandler(call("alice", input()), NOW), "resource-exhausted", "rate-limited");
  });
});

describe("updateTrip", () => {
  it("the owner edits a published trip; status and owner stay", async () => {
    const id = await publish();
    await updateTripHandler(call("alice", { tripId: id, ...input({ minServiceFeeQar: 30, notes: null }) }), NOW);
    const trip = (await db().doc(`trips/${id}`).get()).data()!;
    expect(trip.minServiceFeeQar).toBe(30);
    expect(trip.notes).toBeNull();
    expect(trip.status).toBe("published");
    expect(trip.travelerId).toBe("alice");
  });

  it.each(["status", "travelerId", "travelerSummary", "isSample", "createdAt", "acceptedRequests"])(
    "refuses an attempt to set %s",
    async (key) => {
      const id = await publish();
      await expectCode(
        updateTripHandler(call("alice", { tripId: id, ...input({ [key]: "completed" }) }), NOW),
        "invalid-argument",
        `invalid-${key}`,
      );
    },
  );

  it("another user's trip looks like a missing one", async () => {
    const id = await publish();
    await expectCode(updateTripHandler(call("bob", { tripId: id, ...input() }), NOW), "not-found", "trip-not-found");
  });

  it("refuses cancelled, active and committed trips", async () => {
    const cancelled = await publish();
    await cancelTripHandler(call("alice", { tripId: cancelled }), NOW);
    await expectCode(updateTripHandler(call("alice", { tripId: cancelled, ...input() }), NOW), "failed-precondition", "not-editable");
    const active = await publish();
    await db().doc(`trips/${active}`).update({ status: "active" });
    await expectCode(updateTripHandler(call("alice", { tripId: active, ...input() }), NOW), "failed-precondition", "not-editable");
    const committed = await publish();
    await db().doc(`trips/${committed}`).update({ acceptedRequests: 1 });
    await expectCode(updateTripHandler(call("alice", { tripId: committed, ...input() }), NOW), "failed-precondition", "has-commitments");
  });

  it("checks the times again (no departure in the past)", async () => {
    const id = await publish();
    await expectCode(
      updateTripHandler(call("alice", { tripId: id, ...input({ departureAt: NOW.getTime() - DAY }) }), NOW),
      "invalid-argument",
      "invalid-departureAt",
    );
  });

  it("refuses a suspended owner", async () => {
    const id = await publish();
    await db().doc("users/alice").update({ isSuspended: true });
    await expectCode(updateTripHandler(call("alice", { tripId: id, ...input() }), NOW), "permission-denied", "account-suspended");
  });
});

describe("cancelTrip and completeTrip (state table)", () => {
  it("cancels a published or active trip, with an audit entry", async () => {
    const a = await publish();
    const b = await publish();
    await db().doc(`trips/${b}`).update({ status: "active" });
    await cancelTripHandler(call("alice", { tripId: a }), NOW);
    await cancelTripHandler(call("alice", { tripId: b }), NOW);
    expect(await tripStatus(a)).toBe("cancelled");
    expect(await tripStatus(b)).toBe("cancelled");
    const audit = await db().collection("audit_log").where("tripId", "==", b).where("to", "==", "cancelled").get();
    expect(audit.docs[0].data()).toMatchObject({ from: "active", actor: "owner" });
  });

  it.each(["cancelled", "completed", "expired", "draft"])("cannot cancel a %s trip", async (status) => {
    const id = await publish();
    await db().doc(`trips/${id}`).update({ status });
    await expectCode(cancelTripHandler(call("alice", { tripId: id }), NOW), "failed-precondition", "not-cancellable");
  });

  it("completes an active trip", async () => {
    const id = await publish();
    await db().doc(`trips/${id}`).update({ status: "active" });
    await completeTripHandler(call("alice", { tripId: id }), NOW);
    expect(await tripStatus(id)).toBe("completed");
  });

  it("completes a published trip only after its departure time", async () => {
    const id = await publish();
    await expectCode(completeTripHandler(call("alice", { tripId: id }), NOW), "failed-precondition", "not-completable");
    await completeTripHandler(call("alice", { tripId: id }), new Date(NOW.getTime() + 3 * HOUR));
    expect(await tripStatus(id)).toBe("completed");
  });

  it.each(["cancelled", "completed", "expired"])("cannot complete a %s trip", async (status) => {
    const id = await publish();
    await db().doc(`trips/${id}`).update({ status });
    await expectCode(
      completeTripHandler(call("alice", { tripId: id }), new Date(NOW.getTime() + 3 * HOUR)),
      "failed-precondition",
      "not-completable",
    );
  });

  it("only the owner, signed in and not suspended", async () => {
    const id = await publish();
    await expectCode(cancelTripHandler(call("bob", { tripId: id }), NOW), "not-found");
    await expectCode(completeTripHandler(call("bob", { tripId: id }), NOW), "not-found");
    await expectCode(cancelTripHandler(call(null, { tripId: id }), NOW), "unauthenticated");
    await db().doc("users/alice").update({ isSuspended: true });
    await expectCode(cancelTripHandler(call("alice", { tripId: id }), NOW), "permission-denied");
    await expectCode(completeTripHandler(call("alice", { tripId: id }), NOW), "permission-denied");
  });

  it("refuses extra keys and bad ids", async () => {
    await expectCode(cancelTripHandler(call("alice", { tripId: "x", status: "active" }), NOW), "invalid-argument");
    await expectCode(cancelTripHandler(call("alice", { tripId: "../x" }), NOW), "invalid-argument");
  });
});

describe("scheduled trip job", () => {
  it("decides each move from the times (pure)", () => {
    const at = (h: number): Date => new Date(NOW.getTime() + h * HOUR);
    const t = (status: string, dep: number, ret: number): Record<string, unknown> => ({
      status,
      departureAt: Timestamp.fromDate(at(dep)),
      expectedReturnAt: Timestamp.fromDate(at(ret)),
    });
    expect(lifecycleMove(t("published", 1, 2), NOW)).toBeNull();
    expect(lifecycleMove(t("published", -1, 2), NOW)).toBe("active");
    expect(lifecycleMove(t("published", -3, -1), NOW)).toBe("expired");
    expect(lifecycleMove(t("active", -3, 1), NOW)).toBeNull();
    expect(lifecycleMove(t("active", -3, -1), NOW)).toBe("expired");
    expect(lifecycleMove(t("active", -3, 0), NOW)).toBe("expired");
    for (const s of ["cancelled", "completed", "expired", "draft"]) {
      expect(lifecycleMove(t(s, -3, -1), NOW)).toBeNull();
    }
  });

  it("starts and expires trips, with audit entries, and is idempotent", async () => {
    const soon = await publish(); // departs NOW+2h, back NOW+4h
    const later = await publish("bob", {
      departureAt: NOW.getTime() + 10 * HOUR,
      expectedReturnAt: NOW.getTime() + 12 * HOUR,
    });
    const cancelled = await publish("bob");
    await cancelTripHandler(call("bob", { tripId: cancelled }), NOW);

    const r1 = await runTripLifecycle(new Date(NOW.getTime() + 3 * HOUR));
    expect(r1).toEqual({ activated: 1, expired: 0 });
    expect(await tripStatus(soon)).toBe("active");
    expect(await tripStatus(later)).toBe("published");

    const r2 = await runTripLifecycle(new Date(NOW.getTime() + 5 * HOUR));
    expect(r2).toEqual({ activated: 0, expired: 1 });
    expect(await tripStatus(soon)).toBe("expired");

    // A trip the job never saw while it was on the way: straight to expired.
    const r3 = await runTripLifecycle(new Date(NOW.getTime() + 13 * HOUR));
    expect(r3).toEqual({ activated: 0, expired: 1 });
    expect(await tripStatus(later)).toBe("expired");
    expect(await tripStatus(cancelled)).toBe("cancelled");

    expect(await runTripLifecycle(new Date(NOW.getTime() + 13 * HOUR))).toEqual({ activated: 0, expired: 0 });
    const audit = await db().collection("audit_log").where("tripId", "==", soon).where("actor", "==", "system").get();
    expect(audit.docs.map((d) => d.get("to")).sort()).toEqual(["active", "expired"]);
  });

  it("works in pages", async () => {
    for (let i = 0; i < 5; i++) await publish();
    for (let i = 0; i < 5; i++) await publish("bob");
    const r = await runTripLifecycle(new Date(NOW.getTime() + 3 * HOUR), 3);
    expect(r.activated).toBe(10);
  });

  it("a cancel at the same moment as the job ends in one final status", async () => {
    const id = await publish();
    const later = new Date(NOW.getTime() + 5 * HOUR);
    await db().doc(`trips/${id}`).update({ status: "active" });
    await Promise.allSettled([
      runTripLifecycle(later),
      cancelTripHandler(call("alice", { tripId: id }), later),
    ]);
    const status = await tripStatus(id);
    expect(["cancelled", "expired"]).toContain(status);
    const moves = await db().collection("audit_log").where("tripId", "==", id).where("from", "==", "active").get();
    expect(moves.size).toBe(1);
  });
});

describe("guest copy (trips_public)", () => {
  it("rounds times, drops notes and hides closed trips", () => {
    const trip = {
      travelerId: "alice",
      status: "published",
      notes: "secret detail",
      departureAt: Timestamp.fromDate(new Date("2027-01-10T10:20:00Z")),
      expectedReturnAt: Timestamp.fromDate(new Date("2027-01-10T12:05:00Z")),
      createdAt: Timestamp.fromDate(new Date("2027-01-10T08:47:13Z")),
      updatedAt: Timestamp.now(),
      category: "malls",
    };
    const copy = buildPublicTrip(trip)!;
    expect((copy.departureAt as Timestamp).toDate().toISOString()).toBe("2027-01-10T10:00:00.000Z");
    expect((copy.expectedReturnAt as Timestamp).toDate().toISOString()).toBe("2027-01-10T13:00:00.000Z");
    expect((copy.createdAt as Timestamp).toDate().toISOString()).toBe("2027-01-10T08:00:00.000Z");
    expect(copy.notes).toBeUndefined();
    expect(copy.updatedAt).toBeUndefined();
    expect(copy.timesRounded).toBe(true);
    expect(copy.category).toBe("malls");
    for (const status of ["cancelled", "completed", "expired", "draft"]) {
      expect(buildPublicTrip({ ...trip, status })).toBeNull();
    }
    expect(buildPublicTrip(undefined)).toBeNull();
  });

  it("round helpers keep whole hours", () => {
    const whole = new Date("2027-01-10T10:00:00Z");
    expect(floorHour(whole)).toEqual(whole);
    expect(ceilHour(whole)).toEqual(whole);
  });
});

describe("profile changes reach the trips (BLM-R-0010)", () => {
  it("refreshes the summary on open trips only", async () => {
    const open = await publish();
    const done = await publish();
    await cancelTripHandler(call("alice", { tripId: done }), NOW);
    const before = (await db().doc("users/alice").get()).data()!;
    const after = { ...before, displayName: "Alice K", ratingAvg: 4.8 };
    await db().doc("users/alice").set(after);
    expect(await syncTravelerTrips("alice", before, after)).toEqual({ updated: 1, cancelled: 0 });
    expect((await db().doc(`trips/${open}`).get()).get("travelerSummary.displayName")).toBe("Alice K");
    expect((await db().doc(`trips/${done}`).get()).get("travelerSummary.displayName")).toBe("Alice");
  });

  it("does nothing when nothing public changed, or the profile was deleted", async () => {
    await publish();
    const before = (await db().doc("users/alice").get()).data()!;
    expect(await syncTravelerTrips("alice", before, { ...before, bio: "new bio" })).toEqual({ updated: 0, cancelled: 0 });
    expect(await syncTravelerTrips("alice", before, undefined)).toEqual({ updated: 0, cancelled: 0 });
  });

  it("cancels open trips when the user is suspended", async () => {
    const a = await publish();
    const b = await publish();
    await db().doc(`trips/${b}`).update({ status: "active" });
    const before = (await db().doc("users/alice").get()).data()!;
    const r = await syncTravelerTrips("alice", before, { ...before, isSuspended: true });
    expect(r).toEqual({ updated: 0, cancelled: 2 });
    expect(await tripStatus(a)).toBe("cancelled");
    expect(await tripStatus(b)).toBe("cancelled");
  });
});

describe("account deletion removes trips and favorites of the user (BLM-T-0041)", () => {
  it("deletes trips, guest copies and other users' follows, in pages", async () => {
    const ids = [await publish(), await publish(), await publish()];
    for (const id of ids) await db().doc(`trips_public/${id}`).set({ status: "published" });
    const bobTrip = await publish("bob");
    for (const follower of ["bob", "carol", "dan"]) {
      await db().doc(`favorites/${follower}_traveler_alice`).set({ uid: follower, type: "traveler", targetId: "alice" });
      await db().doc(`favorite_counts/${follower}`).set({ count: 1 });
    }
    await db().doc("favorites/bob_destination_villaggio").set({ uid: "bob", type: "destination", targetId: "villaggio" });

    await deleteTravelerData("alice", 2);

    for (const id of ids) {
      expect((await db().doc(`trips/${id}`).get()).exists).toBe(false);
      expect((await db().doc(`trips_public/${id}`).get()).exists).toBe(false);
    }
    expect((await db().doc(`trips/${bobTrip}`).get()).exists).toBe(true);
    const follows = await db().collection("favorites").where("targetId", "==", "alice").get();
    expect(follows.size).toBe(0);
    expect((await db().doc("favorites/bob_destination_villaggio").get()).exists).toBe(true);
    expect((await db().doc("favorite_counts/carol").get()).get("count")).toBe(0);
  });

  it("deleteMyAccount runs the cleanup", async () => {
    const id = await publish();
    await deleteMyAccountHandler(call("alice"));
    expect((await db().doc(`trips/${id}`).get()).exists).toBe(false);
  });
});

describe("review round 1 additions", () => {
  async function audits(id: string): Promise<Record<string, unknown>[]> {
    const snap = await db().collection("audit_log").where("tripId", "==", id).get();
    return snap.docs.map((d) => d.data());
  }

  it.each([
    ["publishTrip", 10],
    ["updateTrip", 30],
    ["cancelTrip", 20],
    ["completeTrip", 20],
  ] as const)("%s refuses at %i calls a day, allows the last one, resets after 24 h", async (action, max) => {
    const id = await publish();
    const handler = {
      publishTrip: () => publishTripHandler(call("alice", input()), NOW),
      updateTrip: () => updateTripHandler(call("alice", { tripId: id, ...input() }), NOW),
      cancelTrip: () => cancelTripHandler(call("alice", { tripId: id }), NOW),
      completeTrip: () => completeTripHandler(call("alice", { tripId: id }), NOW),
    }[action];
    const startedAt = Timestamp.fromDate(new Date(NOW.getTime() - HOUR));
    await db().doc("rate_limits/alice").set({ [action]: { count: max, startedAt } });
    await expectCode(handler(), "resource-exhausted", "rate-limited");
    // One call left: the limit itself passes (completeTrip then fails on the
    // state table, not on the rate limit).
    await db().doc("rate_limits/alice").set({ [action]: { count: max - 1, startedAt } });
    await handler().catch((e: { message?: string }) => expect(e.message).not.toBe("rate-limited"));
    // An old window is reset.
    await db().doc("rate_limits/alice").set({
      [action]: { count: max, startedAt: Timestamp.fromDate(new Date(NOW.getTime() - DAY - 1)) },
    });
    await handler().catch((e: { message?: string }) => expect(e.message).not.toBe("rate-limited"));
  });

  it("updateTrip refuses a published trip whose departure already passed", async () => {
    const id = await publish();
    const later = new Date(NOW.getTime() + 3 * HOUR); // departure was NOW + 2 h
    await expectCode(
      updateTripHandler(
        call("alice", {
          tripId: id,
          ...input({ departureAt: later.getTime() + HOUR, expectedReturnAt: later.getTime() + 3 * HOUR }),
        }),
        later,
      ),
      "failed-precondition",
      "not-editable",
    );
  });

  it("updateTrip refuses expired and completed trips", async () => {
    for (const status of ["expired", "completed"]) {
      const id = await publish();
      await db().doc(`trips/${id}`).update({ status });
      await expectCode(updateTripHandler(call("alice", { tripId: id, ...input() }), NOW), "failed-precondition", "not-editable");
    }
  });

  it("updateTrip refuses updatedAt and an international trip", async () => {
    const id = await publish();
    await expectCode(
      updateTripHandler(call("alice", { tripId: id, ...input({ updatedAt: 1 }) }), NOW),
      "invalid-argument",
      "invalid-updatedAt",
    );
    await expectCode(
      updateTripHandler(call("alice", { tripId: id, ...input({ isInternational: true }) }), NOW),
      "failed-precondition",
      "international-disabled",
    );
  });

  it("completeTrip refuses a draft trip", async () => {
    const id = await publish();
    await db().doc(`trips/${id}`).update({ status: "draft" });
    await expectCode(completeTripHandler(call("alice", { tripId: id }), NOW), "failed-precondition", "not-completable");
  });

  it("weight 0 is refused and 1 is accepted; departure 30 days + 1 ms is refused", () => {
    const cap = { maxRequests: 3, smallItemsOnly: true, noFragile: false };
    expect(() => parseTripInput(input({ capacity: { ...cap, maxWeightKg: 0 } }), NOW)).toThrow();
    expect(() => parseTripInput(input({ capacity: { ...cap, maxWeightKg: 1 } }), NOW)).not.toThrow();
    const far = NOW.getTime() + 30 * DAY + 1;
    expect(() => parseTripInput(input({ departureAt: far, expectedReturnAt: far + HOUR }), NOW)).toThrow(
      "invalid-departureAt",
    );
  });

  it("lifecycleMove: departure exactly now makes the trip active", () => {
    const data = {
      status: "published",
      departureAt: Timestamp.fromDate(NOW),
      expectedReturnAt: Timestamp.fromDate(new Date(NOW.getTime() + HOUR)),
    };
    expect(lifecycleMove(data, NOW)).toBe("active");
  });

  it("cancel and complete at the same moment: one final status, one audit entry", async () => {
    const id = await publish();
    await db().doc(`trips/${id}`).update({ status: "active" });
    await Promise.allSettled([
      cancelTripHandler(call("alice", { tripId: id }), NOW),
      completeTripHandler(call("alice", { tripId: id }), NOW),
    ]);
    expect(["cancelled", "completed"]).toContain(await tripStatus(id));
    expect((await audits(id)).filter((a) => a.from === "active")).toHaveLength(1);
  });

  it("two cancels at once: one audit entry", async () => {
    const id = await publish();
    await Promise.allSettled([
      cancelTripHandler(call("alice", { tripId: id }), NOW),
      cancelTripHandler(call("alice", { tripId: id }), NOW),
    ]);
    expect(await tripStatus(id)).toBe("cancelled");
    expect((await audits(id)).filter((a) => a.to === "cancelled")).toHaveLength(1);
  });

  it("update and cancel at the same moment: a cancelled trip stays cancelled", async () => {
    const id = await publish();
    await Promise.allSettled([
      updateTripHandler(call("alice", { tripId: id, ...input({ minServiceFeeQar: 40 }) }), NOW),
      cancelTripHandler(call("alice", { tripId: id }), NOW),
    ]);
    expect(await tripStatus(id)).toBe("cancelled");
  });

  it("nothing is left published when deleteMyAccount runs during a publish", async () => {
    await Promise.allSettled([publish(), deleteMyAccountHandler(call("alice"))]);
    const left = await db().collection("trips").where("travelerId", "==", "alice").get();
    expect(left.size).toBe(0);
  });

  it("suspension cancel is audited as system and stays cancelled when lifted", async () => {
    const id = await publish();
    const before = (await db().doc("users/alice").get()).data()!;
    const suspended = { ...before, isSuspended: true };
    await syncTravelerTrips("alice", before, suspended);
    const entry = (await audits(id)).find((a) => a.to === "cancelled");
    expect(entry?.actor).toBe("system");
    await syncTravelerTrips("alice", suspended, { ...suspended, isSuspended: false });
    expect(await tripStatus(id)).toBe("cancelled");
  });

  it("the guest copy has exactly the allowed keys", () => {
    const copy = buildPublicTrip({
      travelerId: "alice",
      travelerSummary: { displayName: "A" },
      destination: {},
      category: "malls",
      startArea: {},
      deliveryMethods: [],
      capacity: {},
      minServiceFeeQar: 1,
      acceptedRequests: 0,
      status: "published",
      isInternational: false,
      isSample: false,
      notes: "x",
      secretField: "y",
      departureAt: Timestamp.fromDate(NOW),
      expectedReturnAt: Timestamp.fromDate(NOW),
      createdAt: Timestamp.fromDate(NOW),
      updatedAt: Timestamp.fromDate(NOW),
    })!;
    expect(Object.keys(copy).sort()).toEqual(
      [
        "acceptedRequests",
        "capacity",
        "category",
        "createdAt",
        "deliveryMethods",
        "departureAt",
        "destination",
        "expectedReturnAt",
        "isInternational",
        "isSample",
        "minServiceFeeQar",
        "startArea",
        "status",
        "timesRounded",
        "travelerId",
        "travelerSummary",
      ].sort(),
    );
  });

  it("syncPublicTrip: overlapping runs end with the latest trip; a closed trip has no copy", async () => {
    const id = await publish();
    await Promise.all([syncPublicTrip(id), syncPublicTrip(id)]);
    expect((await db().doc(`trips_public/${id}`).get()).get("status")).toBe("published");
    await cancelTripHandler(call("alice", { tripId: id }), NOW);
    await Promise.all([syncPublicTrip(id), syncPublicTrip(id)]);
    expect((await db().doc(`trips_public/${id}`).get()).exists).toBe(false);
  });

  it("the job removes a stale guest copy whose trip is closed or gone", async () => {
    const id = await publish();
    await syncPublicTrip(id);
    await db().doc(`trips/${id}`).update({ status: "cancelled" }); // trigger missed
    await db().doc("trips_public/orphan").set({
      status: "published",
      expectedReturnAt: Timestamp.fromDate(new Date(NOW.getTime() - HOUR)),
    });
    await db().doc(`trips_public/${id}`).update({
      expectedReturnAt: Timestamp.fromDate(new Date(NOW.getTime() - HOUR)),
    });
    const r = await runTripLifecycle(NOW);
    expect(r.publicRemoved).toBe(2);
    expect((await db().doc("trips_public/orphan").get()).exists).toBe(false);
    expect((await db().doc(`trips_public/${id}`).get()).exists).toBe(false);
  });

  it("account deletion never makes a follower counter negative", async () => {
    await publish();
    await db().doc("favorites/erin_traveler_alice").set({ uid: "erin", type: "traveler", targetId: "alice" });
    await deleteTravelerData("alice");
    expect((await db().doc("favorite_counts/erin").get()).exists).toBe(false);
  });
});
