import type { CallableRequest } from "firebase-functions/https";
import { afterAll, beforeEach, describe, expect, it } from "vitest";

import { FAVORITES_MAX } from "../src/config";
import {
  parseReportInput,
  parseSetFavoriteInput,
  reportContentHandler,
  reportId,
  setFavoriteHandler,
} from "../src/discovery";
import { db } from "../src/firebase";
import {
  SAMPLE_PLACES,
  SAMPLE_TRAVELERS,
  buildSampleTrips,
  sampleTravelerProfiles,
} from "../src/sample/sample_data";
import { hasContactInfo } from "../src/validation";
import { suspend } from "./helpers/accounts";

function call(uid: string | null, data: unknown = {}): CallableRequest<unknown> {
  return { data, auth: uid ? { uid, token: {} } : undefined } as unknown as CallableRequest<unknown>;
}

async function expectCode(promise: Promise<unknown>, code: string, message?: string): Promise<void> {
  await expect(promise).rejects.toMatchObject(message ? { code, message } : { code });
}

async function clearFirestore(): Promise<void> {
  const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  if (!host) throw new Error("Run with the Firebase emulators (FIRESTORE_EMULATOR_HOST missing)");
  await fetch(`http://${host}/emulator/v1/projects/${projectId}/databases/(default)/documents`, {
    method: "DELETE",
  });
}

const profile = { displayName: "Test", city: "doha" };

beforeEach(async () => {
  await clearFirestore();
  await db().doc("users/alice").set(profile);
  await db().doc("users/bob").set(profile);
  await db().doc("users/suspended").set(profile);
  await suspend("suspended");
  await db().doc("places/villaggio").set({ category: "malls" });
  await db().doc("trips/t1").set({ travelerId: "bob", status: "published" });
  await db().doc("trips/draft").set({ travelerId: "bob", status: "draft" });
});

afterAll(async () => {
  await clearFirestore();
});

describe("setFavorite input", () => {
  it("accepts a valid request and rejects bad ones", () => {
    expect(parseSetFavoriteInput({ type: "traveler", targetId: "bob", saved: true })).toEqual({
      type: "traveler",
      targetId: "bob",
      saved: true,
    });
    const bad = [
      null,
      { type: "trip", targetId: "t1", saved: true },
      { type: "traveler", targetId: "../users/x", saved: true },
      { type: "traveler", targetId: "", saved: true },
      { type: "traveler", targetId: "bob", saved: "yes" },
      { type: "traveler", targetId: "bob", saved: true, uid: "someone" },
    ];
    for (const input of bad) expect(() => parseSetFavoriteInput(input)).toThrow();
  });
});

describe("setFavorite", () => {
  it("follows and unfollows a traveler, idempotently, with a counter", async () => {
    const follow = { type: "traveler", targetId: "bob", saved: true };
    await setFavoriteHandler(call("alice", follow));
    await setFavoriteHandler(call("alice", follow));
    const fav = await db().doc("favorites/alice_traveler_bob").get();
    expect(fav.data()).toMatchObject({ uid: "alice", type: "traveler", targetId: "bob" });
    expect((await db().doc("favorite_counts/alice").get()).get("count")).toBe(1);

    await setFavoriteHandler(call("alice", { ...follow, saved: false }));
    await setFavoriteHandler(call("alice", { ...follow, saved: false }));
    expect((await db().doc("favorites/alice_traveler_bob").get()).exists).toBe(false);
    expect((await db().doc("favorite_counts/alice").get()).get("count")).toBe(0);
  });

  it("saves a destination", async () => {
    await setFavoriteHandler(call("alice", { type: "destination", targetId: "villaggio", saved: true }));
    expect((await db().doc("favorites/alice_destination_villaggio").get()).exists).toBe(true);
  });

  it("refuses signed-out callers, missing targets, self-follow, no profile, suspended", async () => {
    await expectCode(setFavoriteHandler(call(null, { type: "traveler", targetId: "bob", saved: true })), "unauthenticated");
    await expectCode(
      setFavoriteHandler(call("alice", { type: "traveler", targetId: "ghost", saved: true })),
      "not-found",
    );
    await expectCode(
      setFavoriteHandler(call("alice", { type: "destination", targetId: "nowhere", saved: true })),
      "not-found",
    );
    await expectCode(
      setFavoriteHandler(call("alice", { type: "traveler", targetId: "alice", saved: true })),
      "invalid-argument",
    );
    await expectCode(
      setFavoriteHandler(call("noprofile", { type: "traveler", targetId: "bob", saved: true })),
      "failed-precondition",
    );
    await expectCode(
      setFavoriteHandler(call("suspended", { type: "traveler", targetId: "bob", saved: true })),
      "permission-denied",
    );
  });

  it(`stops at ${FAVORITES_MAX} favorites`, async () => {
    await db().doc("favorite_counts/alice").set({ count: FAVORITES_MAX });
    await expectCode(
      setFavoriteHandler(call("alice", { type: "traveler", targetId: "bob", saved: true })),
      "resource-exhausted",
      "favorites-limit",
    );
    // Removing still works at the limit.
    await db().doc("favorites/alice_destination_villaggio").set({ uid: "alice" });
    await setFavoriteHandler(call("alice", { type: "destination", targetId: "villaggio", saved: false }));
    expect((await db().doc("favorite_counts/alice").get()).get("count")).toBe(FAVORITES_MAX - 1);
  });

  it(`favorite number ${FAVORITES_MAX} (one below the limit) is still allowed (BLM-T-0043)`, async () => {
    await db().doc("favorite_counts/alice").set({ count: FAVORITES_MAX - 1 });
    await setFavoriteHandler(call("alice", { type: "traveler", targetId: "bob", saved: true }));
    expect((await db().doc("favorite_counts/alice").get()).get("count")).toBe(FAVORITES_MAX);
    await expectCode(
      setFavoriteHandler(call("alice", { type: "destination", targetId: "villaggio", saved: true })),
      "resource-exhausted",
      "favorites-limit",
    );
  });

  it("two saves of the same favorite at the same time count once (BLM-T-0043)", async () => {
    const save = { type: "traveler", targetId: "bob", saved: true };
    await Promise.all([setFavoriteHandler(call("alice", save)), setFavoriteHandler(call("alice", save))]);
    expect((await db().doc("favorite_counts/alice").get()).get("count")).toBe(1);
    expect((await db().doc("favorites/alice_traveler_bob").get()).exists).toBe(true);
  });

  it("is rate limited (60 calls an hour)", async () => {
    const req = { type: "destination", targetId: "villaggio", saved: true };
    for (let i = 0; i < 60; i++) await setFavoriteHandler(call("alice", req));
    await expectCode(setFavoriteHandler(call("alice", req)), "resource-exhausted", "rate-limited");
  });
});

describe("reportContent", () => {
  const report = { targetType: "trip", targetId: "t1", reason: "scam", note: "  looks fake  " };

  it("validates input", () => {
    expect(parseReportInput(report).note).toBe("looks fake");
    expect(parseReportInput({ ...report, note: "   " }).note).toBeNull();
    const bad = [
      null,
      { ...report, targetType: "admin" },
      { ...report, reason: "boring" },
      { ...report, note: "x".repeat(301) },
      { ...report, reporterId: "bob" },
    ];
    for (const input of bad) expect(() => parseReportInput(input)).toThrow();
  });

  it("stores one report per user per trip, reporter from the sign-in", async () => {
    await reportContentHandler(call("alice", report));
    const doc = await db().doc(`reports/${reportId("alice", "trip", "t1")}`).get();
    expect(doc.data()).toMatchObject({
      reporterId: "alice",
      targetType: "trip",
      targetId: "t1",
      reason: "scam",
      note: "looks fake",
      status: "open",
    });
    await expectCode(reportContentHandler(call("alice", report)), "already-exists", "already-reported");
  });

  it("refuses missing or hidden trips, own trips and signed-out callers", async () => {
    await expectCode(reportContentHandler(call("alice", { ...report, targetId: "ghost" })), "not-found");
    await expectCode(reportContentHandler(call("alice", { ...report, targetId: "draft" })), "not-found");
    await expectCode(reportContentHandler(call("bob", report)), "invalid-argument");
    await expectCode(reportContentHandler(call(null, report)), "unauthenticated");
  });

  it("is rate limited (10 an hour)", async () => {
    for (let i = 0; i < 10; i++) {
      await db().doc(`trips/x${i}`).set({ travelerId: "bob", status: "published" });
      await reportContentHandler(call("alice", { ...report, targetId: `x${i}` }));
    }
    await expectCode(reportContentHandler(call("alice", report)), "resource-exhausted");
  });
});

describe("sample data (seed)", () => {
  const now = new Date("2026-12-15T10:00:00Z");
  const trips = buildSampleTrips(now);

  it("has 40 deterministic trips", () => {
    expect(trips).toHaveLength(40);
    expect(buildSampleTrips(now)).toEqual(trips);
  });

  it("trip traveler summaries hold no private fields", () => {
    for (const t of trips) {
      expect(Object.keys(t.travelerSummary).sort()).toEqual(
        ["displayName", "isTrustedTraveler", "photoPath", "ratingAvg", "ratingCount", "verificationLevel"].sort(),
      );
    }
    for (const p of Object.values(sampleTravelerProfiles(now))) {
      expect(p).not.toHaveProperty("email");
      expect(p).not.toHaveProperty("phone");
    }
  });

  it("trips hold only an area and a public place, never an exact start point", () => {
    for (const t of trips) {
      expect(Object.keys(t.startArea).sort()).toEqual(["id", "name"]);
      expect(SAMPLE_PLACES.map((p) => p.id)).toContain(t.destination.placeId);
      expect(t.isInternational).toBe(false);
      expect(t.expectedReturnAt.getTime()).toBeGreaterThan(t.departureAt.getTime());
      expect(t.acceptedRequests).toBeLessThanOrEqual(t.capacity.maxRequests);
    }
  });

  it("guest-visible text has no contact details", () => {
    for (const t of trips) {
      for (const text of [t.notes, t.destination.name.ar, t.destination.name.en, t.travelerSummary.displayName]) {
        if (text) expect(hasContactInfo(text)).toBe(false);
      }
    }
    for (const t of SAMPLE_TRAVELERS) expect(hasContactInfo(t.displayName)).toBe(false);
  });

  it("covers the states the app must show", () => {
    const statuses = new Set(trips.map((t) => t.status));
    expect(statuses).toEqual(new Set(["published", "active", "cancelled"]));
    expect(trips.some((t) => t.acceptedRequests === t.capacity.maxRequests)).toBe(true);
    expect(trips.some((t) => t.departureAt < now && t.expectedReturnAt > now)).toBe(true);
  });
});
