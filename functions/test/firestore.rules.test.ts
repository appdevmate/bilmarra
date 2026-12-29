import { readFileSync } from "node:fs";
import { resolve } from "node:path";

import {
  RulesTestEnvironment,
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  Firestore,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  limit,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} from "firebase/firestore";
import { afterAll, beforeAll, beforeEach, describe, it } from "vitest";

let env: RulesTestEnvironment;

const publicProfile = {
  displayName: "Sara",
  photoPath: null,
  city: "doha",
  bio: null,
  verificationLevel: 0,
  ratingAvg: 0,
  ratingCount: 0,
  completedOrders: 0,
};

const privateProfile = {
  email: "sara@example.com",
  phone: "+97455512345",
  country: "QA",
  preferredLanguage: "en",
  ageConfirmed18: true,
  acceptedPolicies: [],
};

function db(uid?: string): Firestore {
  const ctx = uid ? env.authenticatedContext(uid) : env.unauthenticatedContext();
  // rules-unit-testing returns the compat type; the modular API accepts it.
  return ctx.firestore() as unknown as Firestore;
}

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-bilmarra",
    firestore: { rules: readFileSync(resolve(__dirname, "../../firestore.rules"), "utf8") },
  });
});

afterAll(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const admin = ctx.firestore();
    await setDoc(doc(admin, "users/alice"), publicProfile);
    await setDoc(doc(admin, "user_private/alice"), privateProfile);
    await setDoc(doc(admin, "users/bob"), { ...publicProfile, displayName: "Bob" });
    await setDoc(doc(admin, "user_private/bob"), privateProfile);
    await setDoc(doc(admin, "app_settings/public"), { internationalTripsEnabled: false });
    await setDoc(doc(admin, "rate_limits/alice"), { createProfile: { count: 1 } });
  });
});

describe("users (public profile)", () => {
  it("signed-in users can read any profile", async () => {
    await assertSucceeds(getDoc(doc(db("bob"), "users/alice")));
  });

  it("signed-out users cannot read profiles", async () => {
    await assertFails(getDoc(doc(db(), "users/alice")));
  });

  it("the app cannot create or delete a profile", async () => {
    await assertFails(setDoc(doc(db("carol"), "users/carol"), publicProfile));
    await assertFails(deleteDoc(doc(db("alice"), "users/alice")));
  });

  it("owner can edit public fields with server time", async () => {
    await assertSucceeds(
      updateDoc(doc(db("alice"), "users/alice"), {
        displayName: "Sara A.",
        city: "al_rayyan",
        bio: "I drive to Lusail every Friday.",
        updatedAt: serverTimestamp(),
      }),
    );
  });

  it("owner can remove the photo but not set a photo path (Phase 6: setProfilePhoto only)", async () => {
    const ref = doc(db("alice"), "users/alice");
    await assertFails(updateDoc(ref, { photoPath: "users/alice/avatar.jpg", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { photoPath: "users/bob/avatar.jpg", updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref, { photoPath: null, updatedAt: serverTimestamp() }));
  });

  it("owner cannot set verificationLevel, rating or suspension", async () => {
    const ref = doc(db("alice"), "users/alice");
    for (const field of ["verificationLevel", "ratingAvg", "ratingCount", "completedOrders", "isSuspended"]) {
      await assertFails(updateDoc(ref, { [field]: 3, updatedAt: serverTimestamp() }));
    }
  });

  it("owner cannot add email or phone fields to the public profile", async () => {
    const ref = doc(db("alice"), "users/alice");
    await assertFails(updateDoc(ref, { email: "a@b.co", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { phone: "+97455512345", updatedAt: serverTimestamp() }));
  });

  it("rejects contact details hidden in name or bio", async () => {
    const ref = doc(db("alice"), "users/alice");
    await assertFails(updateDoc(ref, { bio: "call 55512345", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { bio: "call ٥٥٥١٢٣٤٥", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { bio: "call 5551 2345", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { bio: "call 555-123.45", updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref, { bio: "Trip on 12/1 to Lusail", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { displayName: "sara@mail.com", updatedAt: serverTimestamp() }));
  });

  it("accepts values exactly at the limits", async () => {
    const ref = doc(db("alice"), "users/alice");
    await assertSucceeds(updateDoc(ref, { displayName: "Sa", updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref, { displayName: "x".repeat(50), updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref, { bio: "x".repeat(300), updatedAt: serverTimestamp() }));
  });

  it("rejects a phone number split with non-breaking spaces", async () => {
    const ref = doc(db("alice"), "users/alice");
    await assertFails(updateDoc(ref, { bio: "call 5551\u00a02345", updatedAt: serverTimestamp() }));
  });

  it("rejects bad values and missing server time", async () => {
    const ref = doc(db("alice"), "users/alice");
    await assertFails(updateDoc(ref, { displayName: "S", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { city: "riyadh", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { bio: "x".repeat(301), updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { photoPath: "users/bob/avatar.jpg", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { displayName: "Sara B." }));
  });

  it("owner cannot give themselves roles, admin or verification", async () => {
    const ref = doc(db("alice"), "users/alice");
    for (const field of ["roles", "isAdmin", "verificationLevel", "isSuspended", "ratingAvg"]) {
      await assertFails(updateDoc(ref, { [field]: field === "roles" ? ["admin"] : 5, updatedAt: serverTimestamp() }));
    }
    await assertFails(
      updateDoc(doc(db("alice"), "user_private/alice"), { roles: ["admin"], updatedAt: serverTimestamp() }),
    );
  });

  it("users cannot edit someone else's profile", async () => {
    await assertFails(
      updateDoc(doc(db("bob"), "users/alice"), { displayName: "Hacked", updatedAt: serverTimestamp() }),
    );
  });

  it("a suspended user cannot edit their profile", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "account_status/alice"), { suspended: true });
    });
    await assertFails(
      updateDoc(doc(db("alice"), "users/alice"), { displayName: "Sara", updatedAt: serverTimestamp() }),
    );
  });
});

describe("user_private (owner only)", () => {
  it("owner can read own private data", async () => {
    await assertSucceeds(getDoc(doc(db("alice"), "user_private/alice")));
  });

  it("other users and signed-out users cannot read it", async () => {
    await assertFails(getDoc(doc(db("bob"), "user_private/alice")));
    await assertFails(getDoc(doc(db(), "user_private/alice")));
  });

  it("nobody can list private data", async () => {
    await assertFails(getDocs(collection(db("alice"), "user_private")));
  });

  it("owner can change only the preferred language", async () => {
    const ref = doc(db("alice"), "user_private/alice");
    await assertSucceeds(updateDoc(ref, { preferredLanguage: "ar", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { preferredLanguage: "fr", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { phone: "+97400000000", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { ageConfirmed18: false, updatedAt: serverTimestamp() }));
    await assertFails(
      updateDoc(ref, { acceptedPolicies: [{ type: "terms", version: "fake" }], updatedAt: serverTimestamp() }),
    );
  });

  it("the app cannot create or delete private data", async () => {
    await assertFails(setDoc(doc(db("carol"), "user_private/carol"), privateProfile));
    await assertFails(deleteDoc(doc(db("alice"), "user_private/alice")));
  });
});

describe("saved_locations (owner only, max 10)", () => {
  const location = (uid: string): Record<string, unknown> => ({
    uid,
    label: "Home",
    areaId: "al_wakrah",
    details: "Near the corniche",
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });

  it("owner can create, read, edit and delete a slot", async () => {
    const alice = db("alice");
    const ref = doc(alice, "saved_locations/alice_0");
    await assertSucceeds(setDoc(ref, location("alice")));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(
      getDocs(query(collection(alice, "saved_locations"), where("uid", "==", "alice"))),
    );
    await assertSucceeds(updateDoc(ref, { label: "Work", updatedAt: serverTimestamp() }));
    await assertSucceeds(deleteDoc(ref));
  });

  it("details are optional", async () => {
    const withoutDetails = location("alice");
    delete withoutDetails.details;
    await assertSucceeds(setDoc(doc(db("alice"), "saved_locations/alice_1"), withoutDetails));
  });

  it("an 11th address is impossible (only slots 0-9)", async () => {
    await assertFails(setDoc(doc(db("alice"), "saved_locations/alice_10"), location("alice")));
    await assertFails(setDoc(doc(db("alice"), "saved_locations/alice_x"), location("alice")));
    await assertFails(setDoc(doc(db("alice"), "saved_locations/random"), location("alice")));
  });

  it("users cannot write into or read another user's addresses", async () => {
    await assertFails(setDoc(doc(db("bob"), "saved_locations/alice_0"), location("bob")));
    await assertFails(setDoc(doc(db("bob"), "saved_locations/bob_0"), location("alice")));
    await setDoc(doc(db("alice"), "saved_locations/alice_0"), location("alice"));
    await assertFails(getDoc(doc(db("bob"), "saved_locations/alice_0")));
    await assertFails(getDocs(collection(db("bob"), "saved_locations")));
    await assertFails(deleteDoc(doc(db("bob"), "saved_locations/alice_0")));
  });

  it("rejects bad fields", async () => {
    const ref = doc(db("alice"), "saved_locations/alice_2");
    await assertFails(setDoc(ref, { ...location("alice"), label: "" }));
    await assertFails(setDoc(ref, { ...location("alice"), areaId: "dubai" }));
    await assertFails(setDoc(ref, { ...location("alice"), details: "x".repeat(201) }));
    await assertFails(setDoc(ref, { ...location("alice"), lat: 25.2 }));
    await assertFails(setDoc(ref, { ...location("alice"), createdAt: new Date(0) }));
  });

  it("needs a finished, not suspended profile to write", async () => {
    await assertFails(setDoc(doc(db("carol"), "saved_locations/carol_0"), location("carol")));
    const ref = doc(db("alice"), "saved_locations/alice_4");
    await setDoc(ref, location("alice"));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "account_status/alice"), { suspended: true });
    });
    await assertFails(setDoc(doc(db("alice"), "saved_locations/alice_5"), location("alice")));
    await assertFails(updateDoc(ref, { label: "Work", updatedAt: serverTimestamp() }));
    await assertSucceeds(deleteDoc(ref));
  });

  it("owner cannot move a slot to another user", async () => {
    const ref = doc(db("alice"), "saved_locations/alice_3");
    await setDoc(ref, location("alice"));
    await assertFails(updateDoc(ref, { uid: "bob", updatedAt: serverTimestamp() }));
  });
});

describe("other collections", () => {
  it("anyone can read app_settings, nobody can write it", async () => {
    await assertSucceeds(getDoc(doc(db(), "app_settings/public")));
    await assertFails(setDoc(doc(db("alice"), "app_settings/public"), { internationalTripsEnabled: true }));
  });

  it("rate_limits and account_deletions are closed to the app", async () => {
    await assertFails(getDoc(doc(db("alice"), "rate_limits/alice")));
    await assertFails(setDoc(doc(db("alice"), "rate_limits/alice"), { createProfile: { count: 0 } }));
    await assertFails(getDocs(collection(db("alice"), "account_deletions")));
  });

  it("unknown collections are denied", async () => {
      await assertFails(getDoc(doc(db("alice"), "orders/o1")));
    await assertFails(setDoc(doc(db("alice"), "orders/o1"), { status: "x" }));
  });
});

// ---------- Phase 3: trips, places, favorites, reports ----------

const trip = (status: string, travelerId = "bob"): Record<string, unknown> => ({
  travelerId,
  status,
  category: "malls",
  startArea: { id: "doha" },
  destination: { placeId: "villaggio" },
  departureAt: new Date(Date.now() + 1800_000),
  expectedReturnAt: new Date(Date.now() + 3600_000),
});

describe("trips (signed-in read; guests use trips_public, Phase 4)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const admin = ctx.firestore();
      await setDoc(doc(admin, "trips/published"), trip("published"));
      await setDoc(doc(admin, "trips/active"), trip("active"));
      await setDoc(doc(admin, "trips/draft"), trip("draft"));
      await setDoc(doc(admin, "trips/cancelled"), trip("cancelled"));
      await setDoc(doc(admin, "trips/aliceCancelled"), trip("cancelled", "alice"));
      await setDoc(doc(admin, "trips/aliceExpired"), trip("expired", "alice"));
      await setDoc(doc(admin, "trips/alicePublished"), trip("published", "alice"));
    });
  });

  it("signed-in users can open a published or active trip", async () => {
    await assertSucceeds(getDoc(doc(db("alice"), "trips/published")));
    await assertSucceeds(getDoc(doc(db("alice"), "trips/active")));
  });

  it("guests are refused on trips, even visible ones (D3)", async () => {
    await assertFails(getDoc(doc(db(), "trips/published")));
    const q = query(
      collection(db(), "trips"),
      where("status", "in", ["published", "active"]),
      orderBy("expectedReturnAt"),
      limit(20),
    );
    await assertFails(getDocs(q));
  });

  it("other users cannot open a draft or cancelled trip", async () => {
    await assertFails(getDoc(doc(db("alice"), "trips/cancelled")));
    await assertFails(getDoc(doc(db("alice"), "trips/draft")));
    await assertFails(getDoc(doc(db("bob"), "trips/aliceCancelled")));
  });

  it("the traveler can open their own trip in any status", async () => {
    await assertSucceeds(getDoc(doc(db("alice"), "trips/aliceCancelled")));
    await assertSucceeds(getDoc(doc(db("alice"), "trips/aliceExpired")));
    await assertSucceeds(getDoc(doc(db("bob"), "trips/draft")));
  });

  it("My trips: the traveler lists their own trips, at most 20", async () => {
    const mine = query(
      collection(db("alice"), "trips"),
      where("travelerId", "==", "alice"),
      orderBy("departureAt", "desc"),
      limit(20),
    );
    await assertSucceeds(getDocs(mine));
    const tooMany = query(
      collection(db("alice"), "trips"),
      where("travelerId", "==", "alice"),
      limit(21),
    );
    await assertFails(getDocs(tooMany));
  });

  it("nobody lists another traveler's trips without the visible filter", async () => {
    const theirs = query(
      collection(db("alice"), "trips"),
      where("travelerId", "==", "bob"),
      limit(20),
    );
    await assertFails(getDocs(theirs));
  });

  it("a signed-in user can list visible trips with a status filter and limit 20", async () => {
    const q = query(
      collection(db("alice"), "trips"),
      where("status", "in", ["published", "active"]),
      orderBy("expectedReturnAt"),
      limit(20),
    );
    await assertSucceeds(getDocs(q));
  });

  it("a list without the status filter is denied", async () => {
    await assertFails(getDocs(query(collection(db("alice"), "trips"), limit(5))));
  });

  it("a list that asks for hidden statuses is denied", async () => {
    const trips = collection(db("alice"), "trips");
    await assertFails(getDocs(query(trips, where("status", "in", ["published", "draft"]), limit(20))));
    await assertFails(getDocs(query(trips, where("status", "==", "draft"), limit(20))));
  });

  it("a list over 20 or without a limit is denied", async () => {
    const visible = where("status", "in", ["published", "active"]);
    await assertFails(getDocs(query(collection(db("alice"), "trips"), visible, limit(21))));
    await assertFails(getDocs(query(collection(db("alice"), "trips"), visible)));
  });

  it("the app can never write trips", async () => {
    await assertFails(setDoc(doc(db("alice"), "trips/new"), trip("published", "alice")));
    await assertFails(updateDoc(doc(db("bob"), "trips/published"), { status: "completed" }));
    await assertFails(updateDoc(doc(db("bob"), "trips/published"), { acceptedRequests: 0 }));
    await assertFails(updateDoc(doc(db("alice"), "trips/alicePublished"), { status: "cancelled" }));
    await assertFails(updateDoc(doc(db("alice"), "trips/alicePublished"), { notes: "x" }));
    await assertFails(deleteDoc(doc(db("bob"), "trips/published")));
  });
});

describe("trips_public (guest copy, Phase 4)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const admin = ctx.firestore();
      await setDoc(doc(admin, "trips_public/published"), trip("published"));
      await setDoc(doc(admin, "trips_public/active"), trip("active"));
      await setDoc(doc(admin, "trips_public/cancelled"), trip("cancelled"));
    });
  });

  it("guests and users can open a visible copy", async () => {
    await assertSucceeds(getDoc(doc(db(), "trips_public/published")));
    await assertSucceeds(getDoc(doc(db(), "trips_public/active")));
    await assertSucceeds(getDoc(doc(db("alice"), "trips_public/published")));
  });

  it("a hidden copy cannot be opened", async () => {
    await assertFails(getDoc(doc(db(), "trips_public/cancelled")));
  });

  it("guests list visible copies with a status filter and limit 20", async () => {
    const visible = where("status", "in", ["published", "active"]);
    await assertSucceeds(
      getDocs(query(collection(db(), "trips_public"), visible, orderBy("expectedReturnAt"), limit(20))),
    );
    await assertSucceeds(
      getDocs(query(collection(db(), "trips_public"), visible, orderBy("createdAt", "desc"), limit(20))),
    );
    await assertFails(getDocs(query(collection(db(), "trips_public"), visible, limit(21))));
    await assertFails(getDocs(query(collection(db(), "trips_public"), limit(20))));
  });

  it("nobody writes trips_public", async () => {
    await assertFails(setDoc(doc(db("alice"), "trips_public/x"), trip("published", "alice")));
    await assertFails(updateDoc(doc(db("bob"), "trips_public/published"), { status: "active" }));
    await assertFails(deleteDoc(doc(db(), "trips_public/published")));
  });
});

describe("places (read-only catalog)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "places/villaggio"), { category: "malls" });
    });
  });

  it("anyone can read places, nobody can write them", async () => {
    await assertSucceeds(getDoc(doc(db(), "places/villaggio")));
    await assertSucceeds(getDocs(query(collection(db(), "places"), limit(100))));
    await assertFails(getDocs(collection(db(), "places")));
    await assertFails(setDoc(doc(db("alice"), "places/fake"), { category: "malls" }));
    await assertFails(updateDoc(doc(db("alice"), "places/villaggio"), { category: "other" }));
    await assertFails(deleteDoc(doc(db("alice"), "places/villaggio")));
    await assertFails(getDocs(query(collection(db(), "places"), limit(101))));
  });
});

describe("favorites (owner reads; writes only through setFavorite)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "favorites/alice_destination_villaggio"), {
        uid: "alice",
        type: "destination",
        targetId: "villaggio",
      });
    });
  });

  it("only the owner can read their favorites", async () => {
    await assertSucceeds(getDoc(doc(db("alice"), "favorites/alice_destination_villaggio")));
    await assertSucceeds(getDocs(query(collection(db("alice"), "favorites"), where("uid", "==", "alice"))));
    await assertFails(getDoc(doc(db("bob"), "favorites/alice_destination_villaggio")));
    await assertFails(getDocs(query(collection(db("bob"), "favorites"), where("uid", "==", "alice"))));
    await assertFails(getDoc(doc(db(), "favorites/alice_destination_villaggio")));
    // A guest list, and an owner list without the uid filter, are denied.
    await assertFails(getDocs(query(collection(db(), "favorites"), where("uid", "==", "alice"))));
    await assertFails(getDocs(collection(db("alice"), "favorites")));
  });

  it("the app cannot write favorites directly", async () => {
    await assertFails(
      setDoc(doc(db("alice"), "favorites/alice_traveler_bob"), { uid: "alice", type: "traveler", targetId: "bob" }),
    );
    await assertFails(deleteDoc(doc(db("alice"), "favorites/alice_destination_villaggio")));
    await assertFails(getDoc(doc(db("alice"), "favorite_counts/alice")));
  });
});

describe("reports (only through reportContent)", () => {
  it("the app cannot read or write reports", async () => {
    await assertFails(
      setDoc(doc(db("alice"), "reports/alice_trip_t1"), { reporterId: "alice", targetType: "trip", targetId: "t1" }),
    );
    await assertFails(getDoc(doc(db("alice"), "reports/alice_trip_t1")));
    await assertFails(getDocs(query(collection(db("alice"), "reports"), where("reporterId", "==", "alice"))));
  });
});

describe("trip_requests and offers (the two parties only, Phase 5)", () => {
  const requestDoc = {
    tripId: "t1",
    customerId: "alice",
    travelerId: "bob",
    participantIds: ["alice", "bob"],
    status: "submitted",
    agreedFeeQar: null,
    updatedAt: new Date("2027-01-10T09:00:00Z"),
  };

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const admin = ctx.firestore();
      await setDoc(doc(admin, "users/carol"), { ...publicProfile, displayName: "Carol" });
      await setDoc(doc(admin, "trip_requests/r1"), requestDoc);
      await setDoc(doc(admin, "trip_requests/r1/offers/o1"), { byUid: "alice", byRole: "customer", feeQar: 10, status: "open" });
      await setDoc(doc(admin, "trip_requests/r2"), { ...requestDoc, customerId: "carol", participantIds: ["carol", "bob"] });
    });
  });

  it("the customer and the traveler can read the request and its offers", async () => {
    await assertSucceeds(getDoc(doc(db("alice"), "trip_requests/r1")));
    await assertSucceeds(getDoc(doc(db("bob"), "trip_requests/r1")));
    await assertSucceeds(getDocs(query(collection(db("alice"), "trip_requests/r1/offers"), limit(20))));
    await assertSucceeds(getDoc(doc(db("bob"), "trip_requests/r1/offers/o1")));
  });

  it("anyone else, and guests, cannot read them", async () => {
    await assertFails(getDoc(doc(db("carol"), "trip_requests/r1")));
    await assertFails(getDoc(doc(db(), "trip_requests/r1")));
    await assertFails(getDoc(doc(db("carol"), "trip_requests/r1/offers/o1")));
    await assertFails(getDocs(query(collection(db("carol"), "trip_requests/r1/offers"), limit(20))));
  });

  it("Sent list: filtered on customerId, at most 20", async () => {
    const sent = (uid: string, n: number): ReturnType<typeof query> =>
      query(collection(db(uid), "trip_requests"), where("customerId", "==", uid), orderBy("updatedAt", "desc"), limit(n));
    await assertSucceeds(getDocs(sent("alice", 20)));
    await assertFails(getDocs(sent("alice", 21)));
  });

  it("Received list and one trip's list: filtered on travelerId", async () => {
    await assertSucceeds(
      getDocs(query(collection(db("bob"), "trip_requests"), where("travelerId", "==", "bob"), orderBy("updatedAt", "desc"), limit(20))),
    );
    await assertSucceeds(
      getDocs(
        query(
          collection(db("bob"), "trip_requests"),
          where("travelerId", "==", "bob"),
          where("tripId", "==", "t1"),
          orderBy("updatedAt", "desc"),
          limit(20),
        ),
      ),
    );
  });

  it("a list that is not filtered on the caller is refused", async () => {
    await assertFails(getDocs(query(collection(db("alice"), "trip_requests"), limit(20))));
    await assertFails(getDocs(query(collection(db("alice"), "trip_requests"), where("tripId", "==", "t1"), limit(20))));
    await assertFails(getDocs(query(collection(db("carol"), "trip_requests"), where("customerId", "==", "alice"), limit(20))));
  });

  it("nobody writes requests or offers from the app (status, agreed fee, offers)", async () => {
    await assertFails(setDoc(doc(db("alice"), "trip_requests/new"), { ...requestDoc }));
    await assertFails(updateDoc(doc(db("alice"), "trip_requests/r1"), { agreedFeeQar: 10 }));
    await assertFails(updateDoc(doc(db("bob"), "trip_requests/r1"), { status: "quote_accepted" }));
    await assertFails(deleteDoc(doc(db("alice"), "trip_requests/r1")));
    await assertFails(setDoc(doc(db("bob"), "trip_requests/r1/offers/o2"), { byUid: "bob", feeQar: 15, status: "open" }));
    await assertFails(updateDoc(doc(db("bob"), "trip_requests/r1/offers/o1"), { status: "accepted" }));
  });

  it("the trip's accepted count cannot be written by the app", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "trips/t1"), { travelerId: "bob", status: "published", acceptedRequests: 0 });
    });
    await assertFails(updateDoc(doc(db("bob"), "trips/t1"), { acceptedRequests: 1 }));
  });
});

describe("conversations, messages, shared numbers (the two people only, Phase 6)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const f = ctx.firestore();
      await setDoc(doc(f, "conversations/r1"), {
        requestId: "r1",
        customerId: "alice",
        travelerId: "bob",
        participantIds: ["alice", "bob"],
        state: "open",
        unread: { alice: 0, bob: 1 },
      });
      await setDoc(doc(f, "conversations/r1/messages/alice_m1"), { senderId: "alice", kind: "text", text: "Hello" });
      await setDoc(doc(f, "conversations/r1/shared_phones/alice"), { uid: "alice", phone: "+97455512345" });
      await setDoc(doc(f, "chat_state/bob"), { unreadTotal: 1, unreadBy: { r1: 1 } });
      await setDoc(doc(f, "blocks/alice_bob"), { uid: "alice", blockedUid: "bob" });
    });
  });

  it("both people read the conversation, its messages and a shared number", async () => {
    for (const uid of ["alice", "bob"]) {
      await assertSucceeds(getDoc(doc(db(uid), "conversations/r1")));
      await assertSucceeds(getDoc(doc(db(uid), "conversations/r1/messages/alice_m1")));
      await assertSucceeds(getDocs(query(collection(db(uid), "conversations/r1/messages"), orderBy("createdAt", "desc"), limit(50))));
      await assertSucceeds(getDoc(doc(db(uid), "conversations/r1/shared_phones/alice")));
    }
  });

  it("a third user and a guest read nothing (exit check: only the two people)", async () => {
    for (const ctx of [db("carol"), db()]) {
      await assertFails(getDoc(doc(ctx, "conversations/r1")));
      await assertFails(getDoc(doc(ctx, "conversations/r1/messages/alice_m1")));
      await assertFails(getDocs(query(collection(ctx, "conversations/r1/messages"), limit(50))));
      await assertFails(getDoc(doc(ctx, "conversations/r1/shared_phones/alice")));
    }
  });

  it("a missing conversation is denied like someone else's (no probing)", async () => {
    await assertFails(getDoc(doc(db("alice"), "conversations/nope")));
    await assertFails(getDoc(doc(db("carol"), "conversations/r1")));
  });

  it("lists must filter on the caller and ask for at most 20 / 50", async () => {
    await assertSucceeds(
      getDocs(query(collection(db("alice"), "conversations"), where("participantIds", "array-contains", "alice"), limit(20))),
    );
    await assertFails(getDocs(query(collection(db("alice"), "conversations"), limit(20))));
    await assertFails(
      getDocs(query(collection(db("alice"), "conversations"), where("participantIds", "array-contains", "alice"), limit(21))),
    );
    await assertFails(getDocs(query(collection(db("alice"), "conversations/r1/messages"), limit(51))));
  });

  it("nobody writes chat documents from the app", async () => {
    await assertFails(setDoc(doc(db("alice"), "conversations/r1/messages/alice_m2"), { senderId: "alice", kind: "text", text: "Hi" }));
    await assertFails(updateDoc(doc(db("bob"), "conversations/r1"), { "unread.bob": 0 }));
    await assertFails(updateDoc(doc(db("alice"), "conversations/r1"), { state: "open" }));
    await assertFails(setDoc(doc(db("bob"), "conversations/r1/shared_phones/bob"), { phone: "+97400000000" }));
    await assertFails(setDoc(doc(db("alice"), "conversations/r2"), { participantIds: ["alice", "bob"] }));
    await assertFails(deleteDoc(doc(db("alice"), "conversations/r1/messages/alice_m1")));
  });

  it("chat_state: only its owner reads it, nobody writes it", async () => {
    await assertSucceeds(getDoc(doc(db("bob"), "chat_state/bob")));
    await assertFails(getDoc(doc(db("alice"), "chat_state/bob")));
    await assertFails(setDoc(doc(db("bob"), "chat_state/bob"), { unreadTotal: 0 }));
  });

  it("blocks: the blocker reads it; the blocked person cannot; nobody writes", async () => {
    await assertSucceeds(getDoc(doc(db("alice"), "blocks/alice_bob")));
    await assertSucceeds(getDocs(query(collection(db("alice"), "blocks"), where("uid", "==", "alice"), limit(200))));
    await assertFails(getDocs(query(collection(db("alice"), "blocks"), where("uid", "==", "alice"), limit(201))));
    await assertFails(getDoc(doc(db("bob"), "blocks/alice_bob")));
    await assertFails(getDocs(query(collection(db("bob"), "blocks"), where("blockedUid", "==", "bob"), limit(20))));
    await assertFails(setDoc(doc(db("bob"), "blocks/bob_alice"), { uid: "bob", blockedUid: "alice" }));
    await assertFails(deleteDoc(doc(db("alice"), "blocks/alice_bob")));
  });
});

describe("orders, events, disputes, order_secrets (Phase 7)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const admin = ctx.firestore();
      const parties = { customerId: "alice", travelerId: "bob", participantIds: ["alice", "bob"] };
      await setDoc(doc(admin, "orders/o1"), { ...parties, status: "ready_for_handover", version: 5, updatedAt: new Date() });
      await setDoc(doc(admin, "orders/o1/events/1"), { version: 1, to: "quote_accepted" });
      await setDoc(doc(admin, "order_secrets/o1"), { codeHash: "abc" });
      await setDoc(doc(admin, "disputes/o1_6"), { ...parties, orderId: "o1", openedBy: "alice", note: "Late" });
      await setDoc(doc(admin, "disputes/o1_7"), { ...parties, orderId: "o1", openedBy: null, note: null });
      await setDoc(doc(admin, "disputes/o1_6/private/evidence"), { messages: [] });
      await setDoc(doc(admin, "disputes/o1_6/private/statement_traveler"), { uid: "bob", note: "Not true" });
    });
  });

  it("the two people read the order and its events; a stranger and a guest do not", async () => {
    for (const uid of ["alice", "bob"]) {
      await assertSucceeds(getDoc(doc(db(uid), "orders/o1")));
      await assertSucceeds(getDoc(doc(db(uid), "orders/o1/events/1")));
      await assertSucceeds(getDocs(query(collection(db(uid), "orders/o1/events"), orderBy("version"), limit(50))));
    }
    for (const reader of [db("carol"), db()]) {
      await assertFails(getDoc(doc(reader, "orders/o1")));
      await assertFails(getDoc(doc(reader, "orders/o1/events/1")));
      await assertFails(getDocs(query(collection(reader, "orders/o1/events"), limit(50))));
    }
  });

  it("lists need the own-id filter and a limit", async () => {
    await assertSucceeds(getDocs(query(collection(db("alice"), "orders"), where("customerId", "==", "alice"), limit(20))));
    await assertFails(getDocs(query(collection(db("alice"), "orders"), where("customerId", "==", "alice"), limit(21))));
    await assertFails(getDocs(query(collection(db("alice"), "orders"), limit(20))));
    await assertFails(getDocs(query(collection(db("carol"), "orders"), where("customerId", "==", "alice"), limit(20))));
    await assertFails(getDocs(query(collection(db("alice"), "orders/o1/events"), limit(51))));
  });

  it("nobody can write an order, an event, a dispute or a secret from the app", async () => {
    for (const uid of ["alice", "bob", "carol"]) {
      await assertFails(updateDoc(doc(db(uid), "orders/o1"), { status: "completed" }));
      await assertFails(setDoc(doc(db(uid), "orders/o2"), { customerId: uid, travelerId: "bob", status: "completed" }));
      await assertFails(deleteDoc(doc(db(uid), "orders/o1")));
      await assertFails(setDoc(doc(db(uid), "orders/o1/events/2"), { version: 2, to: "completed" }));
      await assertFails(updateDoc(doc(db(uid), "disputes/o1_6"), { status: "resolved" }));
      await assertFails(setDoc(doc(db(uid), "disputes/o1_9"), { openedBy: uid }));
      await assertFails(setDoc(doc(db(uid), "order_secrets/o1"), { codeHash: "x" }));
    }
  });

  it("the hash of the delivery code cannot be read by anyone", async () => {
    for (const reader of [db("alice"), db("bob"), db("carol"), db()]) {
      await assertFails(getDoc(doc(reader, "order_secrets/o1")));
      await assertFails(getDocs(query(collection(reader, "order_secrets"), limit(1))));
    }
  });

  it("a problem note is read only by the person who opened it; evidence and statements by nobody", async () => {
    await assertSucceeds(getDoc(doc(db("alice"), "disputes/o1_6")));
    await assertFails(getDoc(doc(db("bob"), "disputes/o1_6")));
    await assertFails(getDoc(doc(db("carol"), "disputes/o1_6")));
    // A hold made by the system has no opener.
    for (const reader of [db("alice"), db("bob"), db()]) {
      await assertFails(getDoc(doc(reader, "disputes/o1_7")));
      await assertFails(getDoc(doc(reader, "disputes/o1_6/private/evidence")));
      await assertFails(getDoc(doc(reader, "disputes/o1_6/private/statement_traveler")));
    }
  });
});

describe("reviews (Phase 8)", () => {
  const base = {
    orderId: "o1", fromUid: "alice", toUid: "bob", byRole: "customer", toRole: "traveler",
    scores: { overall: 5 }, text: null,
  };
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const admin = ctx.firestore();
      await setDoc(doc(admin, "reviews/pub"), { ...base, state: "published" });
      await setDoc(doc(admin, "reviews/wait"), { ...base, state: "waiting" });
      await setDoc(doc(admin, "reviews/hid"), { ...base, state: "hidden" });
    });
  });

  it("published: any signed-in user, no guests", async () => {
    await assertSucceeds(getDoc(doc(db("carol"), "reviews/pub")));
    await assertFails(getDoc(doc(db(), "reviews/pub")));
  });

  it("waiting, hidden and missing look the same to the other person", async () => {
    for (const id of ["wait", "hid", "missing"]) await assertFails(getDoc(doc(db("bob"), `reviews/${id}`)));
    await assertSucceeds(getDoc(doc(db("alice"), "reviews/wait")));
    const about = [where("toUid", "==", "bob"), where("toRole", "==", "traveler")];
    await assertFails(getDocs(query(collection(db("bob"), "reviews"), ...about, limit(20))));
    await assertFails(getDocs(query(collection(db("bob"), "reviews"), where("orderId", "==", "o1"), limit(20))));
  });

  it("lists: published ones, or my own, at most 20", async () => {
    const published = [where("toUid", "==", "bob"), where("toRole", "==", "traveler"), where("state", "==", "published")];
    await assertSucceeds(getDocs(query(collection(db("bob"), "reviews"), ...published, limit(20))));
    await assertFails(getDocs(query(collection(db("bob"), "reviews"), ...published, limit(21))));
    const mine = [where("fromUid", "==", "alice"), where("orderId", "==", "o1")];
    await assertSucceeds(getDocs(query(collection(db("alice"), "reviews"), ...mine, limit(1))));
  });

  it("nobody writes from the app", async () => {
    await assertFails(setDoc(doc(db("alice"), "reviews/new"), { ...base, state: "published" }));
    await assertFails(updateDoc(doc(db("alice"), "reviews/wait"), { text: "x" }));
    await assertFails(deleteDoc(doc(db("alice"), "reviews/pub")));
  });
});

describe("notifications (Phase 8)", () => {
  const entry = { uid: "alice", type: "new_request", group: "orders", params: {}, readAt: null };
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "notifications/n1"), entry);
      await setDoc(doc(ctx.firestore(), "notifications/n2"), { ...entry, readAt: new Date() });
    });
  });

  it("only the owner reads, at most 30", async () => {
    await assertSucceeds(getDoc(doc(db("alice"), "notifications/n1")));
    await assertFails(getDoc(doc(db("bob"), "notifications/n1")));
    await assertFails(getDoc(doc(db(), "notifications/n1")));
    const mine = where("uid", "==", "alice");
    await assertSucceeds(getDocs(query(collection(db("alice"), "notifications"), mine, limit(30))));
    await assertFails(getDocs(query(collection(db("alice"), "notifications"), mine, limit(31))));
    await assertFails(getDocs(query(collection(db("bob"), "notifications"), mine, limit(30))));
  });

  it("the owner can only mark as read, once, with server time", async () => {
    const mine = doc(db("alice"), "notifications/n1");
    await assertFails(updateDoc(mine, { readAt: new Date(2020, 1, 1) }));
    await assertFails(updateDoc(mine, { readAt: serverTimestamp(), type: "x" }));
    await assertFails(updateDoc(doc(db("bob"), "notifications/n1"), { readAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(mine, { readAt: serverTimestamp() }));
    await assertFails(updateDoc(mine, { readAt: null }));
    await assertFails(updateDoc(doc(db("alice"), "notifications/n2"), { readAt: serverTimestamp() }));
    await assertFails(deleteDoc(mine));
    await assertFails(setDoc(doc(db("alice"), "notifications/n3"), entry));
  });
});

describe("notification switches (Phase 8)", () => {
  const prefs = { orders: true, messages: false, reviews: true, tripAlerts: true };
  const save = (value: unknown, uid = "alice"): Promise<void> =>
    updateDoc(doc(db(uid), "user_private/alice"), { notificationPrefs: value, updatedAt: serverTimestamp() });

  it("exactly four yes/no values, own document only", async () => {
    await assertSucceeds(save(prefs));
    await assertFails(save(prefs, "bob"));
    await assertFails(save({ ...prefs, extra: true }));
    await assertFails(save({ orders: true }));
    await assertFails(save({ ...prefs, orders: "yes" }));
    await assertFails(save("all"));
  });
});

describe("server-only collections (Phase 8)", () => {
  it.each([
    "rating_votes", "traveler_stats", "trust_pairs", "push_devices", "push_log", "push_claims", "alert_counts",
    "invite_codes", "referrals",
  ])("%s: no read, no write", async (name) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), `${name}/alice`), { uid: "alice" });
    });
    await assertFails(getDoc(doc(db("alice"), `${name}/alice`)));
    await assertFails(setDoc(doc(db("alice"), `${name}/x`), { uid: "alice" }));
  });

  it("the app cannot set the badge or an average", async () => {
    for (const field of ["isTrustedTraveler", "customerRatingAvg", "customerRatingCount", "ratingAvg"]) {
      await assertFails(updateDoc(doc(db("alice"), "users/alice"), { [field]: 5, updatedAt: serverTimestamp() }));
    }
  });
});

describe("Phase 9", () => {
  const seed = (path: string, data: object): Promise<void> =>
    env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore() as unknown as Firestore, path), data);
    });
  const admin = (): Firestore =>
    env.authenticatedContext("boss", { admin: true }).firestore() as unknown as Firestore;

  it("profiles: one at a time; suspended and missing are denied alike; nobody can list", async () => {
    await assertSucceeds(getDoc(doc(db("bob"), "users/alice")));
    await seed("account_status/alice", { suspended: true });
    await assertFails(getDoc(doc(db("bob"), "users/alice")));
    await assertFails(getDoc(doc(db("bob"), "users/missing")));
    await assertSucceeds(getDoc(doc(db("alice"), "users/alice")));
    await assertSucceeds(getDoc(doc(db("carol"), "users/carol")));
    await seed("account_status/alice", { suspended: false });
    await assertSucceeds(getDoc(doc(db("bob"), "users/alice")));
    await assertFails(getDocs(query(collection(db("bob"), "users"), limit(1))));
    await assertFails(getDocs(query(collection(admin(), "users"), limit(1))));
  });

  it("server-only collections stay closed, also with an admin claim", async () => {
    for (const path of [
      "account_status/alice", "sanctions/s", "admin_audit_logs/l", "admin_accounts/alice", "moderation/words",
      "reports/r", "disputes/d", "disputes/d/private/evidence", "order_secrets/o", "push_devices/p",
      "traveler_verifications/alice/private/review",
    ]) {
      await seed(path, { uid: "alice", customerId: "alice", travelerId: "bob" });
      for (const who of [db(), db("alice"), admin()]) {
        await assertFails(setDoc(doc(who, path), { uid: "alice" }));
      }
      for (const who of [db(), admin()]) await assertFails(getDoc(doc(who, path)));
    }
    for (const path of ["account_status/alice", "sanctions/s", "admin_accounts/alice", "traveler_verifications/alice/private/review"]) {
      await assertFails(getDoc(doc(db("alice"), path)));
    }
    await assertFails(getDoc(doc(admin(), "user_private/alice")));
  });

  it("help requests: read by their person only, never written by the app", async () => {
    await seed("support_requests/s1", { uid: "alice", status: "waiting", updatedAt: new Date() });
    await seed("support_requests/s1/messages/m1", { byRole: "admin", text: "Hi", createdAt: new Date() });
    const mine = (who: Firestore, uid: string, n = 20): ReturnType<typeof getDocs> =>
      getDocs(query(collection(who, "support_requests"), where("uid", "==", uid), orderBy("updatedAt", "desc"), limit(n)));
    const messages = (who: Firestore, n = 50): ReturnType<typeof getDocs> =>
      getDocs(query(collection(who, "support_requests/s1/messages"), orderBy("createdAt"), limit(n)));
    await assertSucceeds(getDoc(doc(db("alice"), "support_requests/s1")));
    await assertSucceeds(mine(db("alice"), "alice"));
    await assertSucceeds(messages(db("alice")));
    await assertFails(mine(db("alice"), "alice", 21));
    await assertFails(messages(db("alice"), 51));
    for (const who of [db(), db("bob"), admin()]) {
      await assertFails(getDoc(doc(who, "support_requests/s1")));
      await assertFails(mine(who, "alice"));
      await assertFails(messages(who));
    }
    await assertFails(updateDoc(doc(db("alice"), "support_requests/s1"), { status: "closed" }));
    await assertFails(setDoc(doc(db("alice"), "support_requests/s1/messages/m2"), { byRole: "admin", text: "x" }));
    // Suspended people still read the answer.
    await seed("account_status/alice", { suspended: true });
    await assertSucceeds(messages(db("alice")));
  });

  it("identity check: its person reads the status and cannot write it", async () => {
    await seed("traveler_verifications/alice", { uid: "alice", status: "pending" });
    await assertSucceeds(getDoc(doc(db("alice"), "traveler_verifications/alice")));
    await assertFails(getDoc(doc(db("bob"), "traveler_verifications/alice")));
    await assertFails(setDoc(doc(db("alice"), "traveler_verifications/alice"), { uid: "alice", status: "approved" }));
  });
});
