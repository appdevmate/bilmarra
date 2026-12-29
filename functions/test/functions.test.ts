import type { CallableRequest } from "firebase-functions/https";
import { afterAll, beforeEach, describe, expect, it } from "vitest";

import { deleteMyAccountHandler } from "../src/account";
import { DEFAULT_POLICY_VERSIONS } from "../src/config";
import { adminAuth, bucket, db } from "../src/firebase";
import { createProfileHandler, refreshVerificationHandler } from "../src/profile";
import { enforceRateLimit } from "../src/rate_limit";
import { hasContactInfo, parseCreateProfileInput } from "../src/validation";

const now = (): number => Math.floor(Date.now() / 1000);

function call(uid: string | null, data: unknown = {}, authTime = now()): CallableRequest<unknown> {
  return {
    data,
    auth: uid ? { uid, token: { auth_time: authTime } } : undefined,
  } as unknown as CallableRequest<unknown>;
}

const validInput = {
  displayName: "  Sara   Al-Kuwari ",
  city: "doha",
  preferredLanguage: "ar",
  bio: "",
  ageConfirmed18: true,
  acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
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

beforeEach(async () => {
  await clearAll();
  await adminAuth().createUser({
    uid: "alice",
    email: "alice@example.com",
    emailVerified: true,
    phoneNumber: "+97455512345",
  });
  await adminAuth().createUser({ uid: "bob", email: "bob@example.com", emailVerified: false });
});

afterAll(async () => {
  await clearAll();
});

describe("validation", () => {
  it("normalises valid input", () => {
    const parsed = parseCreateProfileInput(validInput);
    expect(parsed.displayName).toBe("Sara Al-Kuwari");
    expect(parsed.bio).toBeNull();
  });

  it("rejects unknown fields, missing 18+, bad city, contact info", () => {
    const bad = [
      { ...validInput, verificationLevel: 3 },
      { ...validInput, ageConfirmed18: false },
      { ...validInput, ageConfirmed18: "true" },
      { ...validInput, city: "dubai" },
      { ...validInput, displayName: "S" },
      { ...validInput, bio: "whatsapp 55512345" },
      { ...validInput, preferredLanguage: "fr" },
      { ...validInput, acceptedPolicyVersions: { terms: "x" } },
      null,
      [],
    ];
    for (const input of bad) {
      expect(() => parseCreateProfileInput(input)).toThrow();
    }
  });

  it("finds phone numbers in Western and Arabic digits, and emails", () => {
    expect(hasContactInfo("call 3344 5566")).toBe(true);
    expect(hasContactInfo("call 3344-55.66")).toBe(true);
    expect(hasContactInfo("+974 5555 1234")).toBe(true);
    expect(hasContactInfo("1 2 3 4")).toBe(false);
    expect(hasContactInfo("call 33445566")).toBe(true);
    expect(hasContactInfo("اتصل ٣٣٤٤٥٥٦٦")).toBe(true);
    expect(hasContactInfo("me@site.qa")).toBe(true);
    expect(hasContactInfo("Trip on 12/1")).toBe(false);
  });
});

describe("createProfile", () => {
  it("refuses signed-out callers", async () => {
    await expectCode(createProfileHandler(call(null, validInput)), "unauthenticated");
  });

  it("creates public and private documents with server-set fields", async () => {
    const result = await createProfileHandler(call("alice", validInput));
    expect(result.verificationLevel).toBe(1);

    const pub = (await db().doc("users/alice").get()).data()!;
    expect(pub.displayName).toBe("Sara Al-Kuwari");
    expect(pub.verificationLevel).toBe(1);
    expect(pub).not.toHaveProperty("isSuspended");
    expect(pub).not.toHaveProperty("email");
    expect(pub).not.toHaveProperty("phone");
    expect(pub.createdAt).toBeDefined();

    const priv = (await db().doc("user_private/alice").get()).data()!;
    expect(priv.email).toBe("alice@example.com");
    expect(priv.phone).toBe("+97455512345");
    expect(priv.ageConfirmed18).toBe(true);
    expect(priv.country).toBe("QA");
    const policies = priv.acceptedPolicies as Array<{ type: string; version: string }>;
    expect(policies).toHaveLength(3);
    expect(policies[0].version).toBe(DEFAULT_POLICY_VERSIONS.terms);
  });

  it("gives level 0 without a verified email and phone", async () => {
    const result = await createProfileHandler(call("bob", validInput));
    expect(result.verificationLevel).toBe(0);
  });

  it("cannot overwrite an existing profile", async () => {
    await createProfileHandler(call("alice", validInput));
    await expectCode(createProfileHandler(call("alice", validInput)), "already-exists");
  });

  it("refuses policy versions that are not the current ones", async () => {
    await db().doc("app_settings/public").set({
      policyVersions: { ...DEFAULT_POLICY_VERSIONS, terms: "2027-01-01" },
    });
    await expectCode(createProfileHandler(call("alice", validInput)), "failed-precondition", "policy-outdated");
    await createProfileHandler(
      call("alice", {
        ...validInput,
        acceptedPolicyVersions: { ...DEFAULT_POLICY_VERSIONS, terms: "2027-01-01" },
      }),
    );
    const priv = (await db().doc("user_private/alice").get()).data()!;
    const policies = priv.acceptedPolicies as Array<{ type: string; version: string }>;
    expect(policies[0]).toMatchObject({ type: "terms", version: "2027-01-01" });
  });

  it("rejects invalid input", async () => {
    await expectCode(
      createProfileHandler(call("alice", { ...validInput, ageConfirmed18: false })),
      "invalid-argument",
    );
  });
});

describe("refreshVerification", () => {
  it("needs a profile", async () => {
    await expectCode(refreshVerificationHandler(call("bob")), "failed-precondition", "no-profile");
  });

  it("moves to level 1 once email and phone are verified", async () => {
    await createProfileHandler(call("bob", validInput));
    expect((await refreshVerificationHandler(call("bob"))).verificationLevel).toBe(0);

    await adminAuth().updateUser("bob", { emailVerified: true, phoneNumber: "+97466612345" });
    expect((await refreshVerificationHandler(call("bob"))).verificationLevel).toBe(1);
    const priv = (await db().doc("user_private/bob").get()).data()!;
    expect(priv.phone).toBe("+97466612345");
  });

  it("never lowers level 2 or 3", async () => {
    await createProfileHandler(call("bob", validInput));
    await db().doc("users/bob").update({ verificationLevel: 2 });
    expect((await refreshVerificationHandler(call("bob"))).verificationLevel).toBe(2);
  });
});

describe("rate limits", () => {
  it("blocks the call after the limit, then resets after the window", async () => {
    const start = new Date("2026-12-15T10:00:00Z");
    for (let i = 0; i < 10; i++) await enforceRateLimit("carol", "refreshVerification", start);
    await expectCode(enforceRateLimit("carol", "refreshVerification", start), "resource-exhausted");
    const later = new Date(start.getTime() + 3601 * 1000);
    await enforceRateLimit("carol", "refreshVerification", later);
  });
});

describe("rate limits in the callables", () => {
  it("refreshVerification stops after 10 calls in an hour", async () => {
    await createProfileHandler(call("alice", validInput));
    for (let i = 0; i < 10; i++) await refreshVerificationHandler(call("alice"));
    await expectCode(refreshVerificationHandler(call("alice")), "resource-exhausted");
  });
});

describe("deleteMyAccount", () => {
  async function seedAccount(): Promise<void> {
    await createProfileHandler(call("alice", validInput));
    await db().doc("saved_locations/alice_0").set({ uid: "alice", label: "Home", areaId: "doha" });
    await db().doc("saved_locations/alice_1").set({ uid: "alice", label: "Work", areaId: "doha" });
    await db().doc("saved_locations/bob_0").set({ uid: "bob", label: "Home", areaId: "doha" });
    await db().doc("favorites/alice_destination_villaggio").set({ uid: "alice", type: "destination", targetId: "villaggio" });
    await db().doc("favorites/bob_traveler_alice").set({ uid: "bob", type: "traveler", targetId: "alice" });
    await db().doc("favorite_counts/alice").set({ count: 1 });
    await bucket().file("users/alice/avatar.jpg").save(Buffer.from("x"), { contentType: "image/jpeg" });
    await bucket().file("users/bob/avatar.jpg").save(Buffer.from("x"), { contentType: "image/jpeg" });
  }

  it("needs a recent sign-in", async () => {
    await seedAccount();
    await expectCode(
      deleteMyAccountHandler(call("alice", {}, now() - 600)),
      "failed-precondition",
      "recent-sign-in-required",
    );
    expect((await db().doc("users/alice").get()).exists).toBe(true);
  });

  it("refuses signed-out callers", async () => {
    await expectCode(deleteMyAccountHandler(call(null)), "unauthenticated");
  });

  it("accepts a sign-in exactly 5 minutes old, refuses one second more", async () => {
    await seedAccount();
    const fixedNow = 2_000_000_000;
    await expectCode(
      deleteMyAccountHandler(call("alice", {}, fixedNow - 301), fixedNow),
      "failed-precondition",
      "recent-sign-in-required",
    );
    await expect(deleteMyAccountHandler(call("alice", {}, fixedNow - 300), fixedNow)).resolves.toEqual({
      deleted: true,
    });
  });

  it("removes profile, private data, addresses, photos and the Auth user", async () => {
    await seedAccount();
    await deleteMyAccountHandler(call("alice"));

    expect((await db().doc("users/alice").get()).exists).toBe(false);
    expect((await db().doc("user_private/alice").get()).exists).toBe(false);
    expect((await db().collection("saved_locations").where("uid", "==", "alice").get()).empty).toBe(true);
    expect((await db().doc("rate_limits/alice").get()).exists).toBe(false);
    expect((await db().collection("favorites").where("uid", "==", "alice").get()).empty).toBe(true);
    expect((await db().doc("favorite_counts/alice").get()).exists).toBe(false);
    const [aliceFiles] = await bucket().getFiles({ prefix: "users/alice/" });
    expect(aliceFiles).toHaveLength(0);
    await expect(adminAuth().getUser("alice")).rejects.toMatchObject({ code: "auth/user-not-found" });

    // Other users' data stays, except their follow of Alice (Phase 4,
    // BLM-T-0041: it pointed to a person who no longer exists).
    expect((await db().doc("saved_locations/bob_0").get()).exists).toBe(true);
    expect((await db().doc("favorites/bob_traveler_alice").get()).exists).toBe(false);
    const [bobFiles] = await bucket().getFiles({ prefix: "users/bob/" });
    expect(bobFiles).toHaveLength(1);
    await bucket().deleteFiles({ prefix: "users/bob/" });

    // Audit entry without personal data.
    const audit = await db().collection("account_deletions").get();
    expect(audit.size).toBe(1);
    expect(Object.keys(audit.docs[0].data()).sort()).toEqual(["deletedAt", "method"]);
  });

  it("can be retried after the Auth user is already gone", async () => {
    await seedAccount();
    await adminAuth().deleteUser("alice");
    await expect(deleteMyAccountHandler(call("alice"))).resolves.toEqual({ deleted: true });
    expect((await db().doc("users/alice").get()).exists).toBe(false);
  });
});
