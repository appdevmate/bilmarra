/* eslint-disable @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-return,
   @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-argument --
   Firestore test data is untyped. */
/**
 * Phase 5: createRequest, makeOffer, acceptOffer, declineRequest,
 * cancelRequest, markRequestSeen, the request job, the trip and profile
 * sync and account-deletion scrubbing. Runs against the Firestore, Auth and
 * Storage emulators.
 */
import { GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { afterAll, beforeEach, describe, expect, it } from "vitest";

import { deleteMyAccountHandler } from "../src/account";
import { REQUEST_LIMITS } from "../src/config";
import { adminAuth, bucket, db } from "../src/firebase";
import {
  REQUEST_INPUT_KEYS,
  acceptOfferHandler,
  cancelRequestHandler,
  createRequestHandler,
  declineRequestHandler,
  deleteRequestData,
  makeOfferHandler,
  markRequestSeenHandler,
  parseProductUrl,
  parseRequestInput,
  runRequestLifecycle,
  syncTripRequests,
  syncUserRequests,
} from "../src/requests";
import { cancelOrderHandler } from "../src/orders";
import { cancelTripHandler, publishTripHandler, updateTripHandler } from "../src/trips";
import { hasExif, jpegWithGps, realJpeg } from "./helpers/images";

const HOUR = 3600_000;
const JPEG = (size = 2048): Buffer => Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(size - 4)]);
const NOW = new Date("2027-01-10T09:00:00Z");

function call(uid: string | null, data: unknown = {}): CallableRequest<unknown> {
  return {
    data,
    auth: uid ? { uid, token: { auth_time: Math.floor(Date.now() / 1000) } } : undefined,
  } as unknown as CallableRequest<unknown>;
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

function tripInput(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    placeId: "villaggio",
    category: "malls",
    departureAt: NOW.getTime() + 2 * HOUR,
    expectedReturnAt: NOW.getTime() + 30 * HOUR,
    startAreaId: "doha",
    deliveryMethods: ["meetPublic"],
    capacity: { maxRequests: 2, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 },
    minServiceFeeQar: 10,
    notes: null,
    ...overrides,
  };
}

function reqInput(tripId: string, overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    tripId,
    itemName: "Starbucks coffee",
    description: "Caramel latte, large",
    quantity: 2,
    estimatedPriceQar: 40,
    maxBudgetQar: 50,
    suggestedFeeQar: 10,
    productUrl: null,
    brand: "Starbucks",
    altAllowed: true,
    deliveryMethod: "meetPublic",
    instructions: "No sugar please",
    allowedItemConfirmed: true,
    ...overrides,
  };
}

async function clearAll(): Promise<void> {
  const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  if (!host) throw new Error("Run with the Firebase emulators (FIRESTORE_EMULATOR_HOST missing)");
  await fetch(`http://${host}/emulator/v1/projects/${projectId}/databases/(default)/documents`, {
    method: "DELETE",
  });
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
  await bucket().deleteFiles({ prefix: "request_" }).catch(() => undefined);
}

async function expectCode(promise: Promise<unknown>, code: string, message?: string): Promise<void> {
  await expect(promise).rejects.toMatchObject(message ? { code, message } : { code });
}

async function publish(uid = "trav", overrides: Record<string, unknown> = {}): Promise<string> {
  const { tripId } = await publishTripHandler(call(uid, tripInput(overrides)), NOW);
  return tripId;
}

async function ask(uid: string, tripId: string, overrides: Record<string, unknown> = {}): Promise<string> {
  const { requestId } = await createRequestHandler(call(uid, reqInput(tripId, overrides)), NOW);
  return requestId;
}

async function req(id: string): Promise<FirebaseFirestore.DocumentData> {
  return (await db().doc(`trip_requests/${id}`).get()).data()!;
}

async function offers(id: string): Promise<FirebaseFirestore.DocumentData[]> {
  const snap = await db().collection(`trip_requests/${id}/offers`).orderBy("createdAt").get();
  return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
}

async function accepted(tripId: string): Promise<number> {
  return Number((await db().doc(`trips/${tripId}`).get()).get("acceptedRequests"));
}

async function counter(uid: string, requestId: string, feeQar: number, now = NOW): Promise<string> {
  const { openOfferId } = await req(requestId);
  const { offerId } = await makeOfferHandler(call(uid, { requestId, feeQar, replacesOfferId: openOfferId }), now);
  return offerId;
}

/** Cancels the order of an agreed request (Phase 7: cancelOrder). */
async function cancelAgreed(uid: string, requestId: string): Promise<void> {
  const from = String((await db().doc(`orders/${requestId}`).get()).get("status"));
  await cancelOrderHandler(call(uid, { orderId: requestId, fromStatus: from, reason: "other" }), NOW);
}

async function accept(uid: string, requestId: string, now = NOW): Promise<unknown> {
  const r = await req(requestId);
  // A closed request has no open offer: send the last one, as a stale app would.
  return acceptOfferHandler(call(uid, { requestId, offerId: r.openOfferId ?? r.acceptedOfferId ?? "closed", feeQar: r.currentFeeQar }), now);
}

beforeEach(async () => {
  await clearAll();
  const people: [string, string, string | undefined][] = [
    ["trav", "Tariq", "+97455500001"],
    ["cust", "Carol", "+97455500002"],
    ["cust2", "Dina", "+97455500003"],
    ["cust3", "Eman", "+97455500004"],
    ["nophone", "No Phone", undefined],
  ];
  for (const [uid, name, phone] of people) {
    await adminAuth().createUser({ uid, email: `${uid}@example.com`, ...(phone ? { phoneNumber: phone } : {}) });
    await db().doc(`users/${uid}`).set({ ...profile, displayName: name });
  }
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

// ------------------------------------------------------------- input

describe("request input (D1 limits)", () => {
  it("accepts valid input and cleans text", () => {
    const parsed = parseRequestInput(reqInput("t1", { itemName: "  Big   box ", description: "  " }));
    expect(parsed.itemName).toBe("Big box");
    expect(parsed.description).toBeNull();
    expect(parsed.hasPhoto).toBe(false);
  });

  it.each(["status", "customerId", "travelerId", "agreedFeeQar", "offerCount", "createdAt", "isSample", "openOfferId"])(
    "refuses the server-only key %s",
    (key) => {
      expect(() => parseRequestInput(reqInput("t1", { [key]: "x" }))).toThrow(`invalid-${key}`);
    },
  );

  it("lists exactly the allowed keys", () => {
    expect([...REQUEST_INPUT_KEYS].sort()).toEqual(
      [
        "allowedItemConfirmed", "altAllowed", "brand", "deliveryMethod", "description", "estimatedPriceQar",
        "hasPhoto", "instructions", "itemName", "maxBudgetQar", "productUrl", "quantity", "suggestedFeeQar", "tripId",
      ].sort(),
    );
  });

  it.each([
    ["item name too short", { itemName: "a" }, "invalid-itemName"],
    ["item name too long", { itemName: "x".repeat(61) }, "invalid-itemName"],
    ["description too long", { description: "x".repeat(301) }, "invalid-description"],
    ["brand too long", { brand: "x".repeat(41) }, "invalid-brand"],
    ["instructions too long", { instructions: "x".repeat(301) }, "invalid-instructions"],
    ["quantity 0", { quantity: 0 }, "invalid-quantity"],
    ["quantity 21", { quantity: 21 }, "invalid-quantity"],
    ["quantity 1.5", { quantity: 1.5 }, "invalid-quantity"],
    ["price 0", { estimatedPriceQar: 0 }, "invalid-estimatedPriceQar"],
    ["price over 1000 (high value)", { estimatedPriceQar: 1001, maxBudgetQar: 1001 }, "invalid-estimatedPriceQar"],
    ["budget below price", { maxBudgetQar: 39 }, "invalid-maxBudgetQar"],
    ["budget over 1000", { maxBudgetQar: 1001 }, "invalid-maxBudgetQar"],
    ["fee negative", { suggestedFeeQar: -1 }, "invalid-suggestedFeeQar"],
    ["fee over 1000", { suggestedFeeQar: 1001 }, "invalid-suggestedFeeQar"],
    ["fee as text", { suggestedFeeQar: "10" }, "invalid-suggestedFeeQar"],
    ["unknown delivery", { deliveryMethod: "drone" }, "invalid-deliveryMethod"],
    ["allowed item not ticked", { allowedItemConfirmed: false }, "invalid-allowedItemConfirmed"],
    ["alt allowed missing", { altAllowed: undefined }, "invalid-altAllowed"],
  ])("refuses %s", (_name, overrides, message) => {
    expect(() => parseRequestInput(reqInput("t1", overrides))).toThrow(message);
  });

  it("accepts the other edges", () => {
    expect(() =>
      parseRequestInput(
        reqInput("t1", {
          itemName: "x".repeat(60),
          quantity: 1,
          estimatedPriceQar: 1,
          maxBudgetQar: 1,
          suggestedFeeQar: 1000,
          instructions: "x".repeat(300),
        }),
      ),
    ).not.toThrow();
    expect(() => parseRequestInput(reqInput("t1", { itemName: "x".repeat(61) }))).toThrow("invalid-itemName");
    expect(() => parseRequestInput(reqInput("t1", { instructions: "x".repeat(301) }))).toThrow("invalid-instructions");
  });

  it("accepts the edges", () => {
    expect(() =>
      parseRequestInput(
        reqInput("t1", {
          itemName: "ab",
          quantity: 20,
          estimatedPriceQar: 1000,
          maxBudgetQar: 1000,
          suggestedFeeQar: 0,
          description: "x".repeat(300),
          brand: "x".repeat(40),
        }),
      ),
    ).not.toThrow();
  });

  it.each(["itemName", "description", "brand", "instructions"])(
    "refuses contact details and links in %s",
    (field) => {
      for (const bad of ["call 55512345", "me@mail.com", "whatsapp me", "see www.shop.com", "@myhandle"]) {
        expect(() => parseRequestInput(reqInput("t1", { [field]: `Item ${bad}` }))).toThrow("contact-info");
      }
    },
  );
});

describe("product link rules", () => {
  it.each([
    "https://www.amazon.ae/dp/B0123",
    "https://shop.example.qa/item?id=42",
    "https://www.ikea.com:443/qa/en/p/lamp",
  ])("accepts %s", (url) => {
    expect(parseProductUrl(url)).toMatch(/^https:\/\//);
  });

  it.each([
    ["http", "http://shop.example.com/x"],
    ["javascript", "javascript:alert(1)"],
    ["userinfo", "https://user@shop.example.com/x"],
    ["password", "https://a:b@shop.example.com/x"],
    ["IP host", "https://10.0.0.1/x"],
    ["IPv6 host", "https://[::1]/x"],
    ["other port", "https://shop.example.com:8443/x"],
    ["punycode", "https://xn--80ak6aa92e.com/x"],
    ["WhatsApp", "https://wa.me/97455512345"],
    ["Telegram", "https://t.me/someone"],
    ["Instagram subdomain", "https://www.instagram.com/someone"],
    ["link page", "https://linktr.ee/someone"],
    ["short link", "https://bit.ly/abc"],
    ["phone in query", "https://shop.example.com/x?call=55512345"],
    ["encoded email", "https://shop.example.com/x?e=me%40mail.com"],
    ["too long", `https://shop.example.com/${"x".repeat(500)}`],
    ["space", "https://shop.example.com/a b"],
    ["no dot", "https://localhost/x"],
    ["trailing dot WhatsApp", "https://wa.me./97455512345"],
    ["trailing dot upper case", "https://WWW.INSTAGRAM.COM./someone"],
    ["empty label", "https://shop..com/x"],
    ["not text", 42],
  ])("refuses %s", (_name, url) => {
    expect(() => parseProductUrl(url)).toThrow("invalid-productUrl");
  });

  it("empty means no link", () => {
    expect(parseProductUrl("  ")).toBeNull();
    expect(parseProductUrl(null)).toBeNull();
  });
});

// ------------------------------------------------------------ create

describe("createRequest", () => {
  it("creates a submitted request with offer 1 and safe copies only", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId, { productUrl: "https://www.amazon.ae/dp/B0123" });
    const r = await req(id);
    expect(r.status).toBe("submitted");
    expect(r.customerId).toBe("cust");
    expect(r.travelerId).toBe("trav");
    expect(r.participantIds).toEqual(["cust", "trav"]);
    expect(r.currentFeeQar).toBe(10);
    expect(r.agreedFeeQar).toBeNull();
    expect(r.offerCount).toBe(1);
    expect(r.openOfferBy).toBe("customer");
    expect(r.item.url).toBe("https://www.amazon.ae/dp/B0123");
    expect(r.allowedItemConfirmed.guidelinesVersion).toBeTypeOf("string");
    // Only public summary fields; no phone, email or private data anywhere.
    const PERSON_FIELDS = [
      "customerRatingAvg", "customerRatingCount", "displayName", "isTrustedTraveler", "photoPath", "ratingAvg",
      "ratingCount", "verificationLevel",
    ];
    expect(Object.keys(r.customerSummary).sort()).toEqual(PERSON_FIELDS);
    expect(Object.keys(r.tripSummary.traveler).sort()).toEqual(PERSON_FIELDS);
    expect(JSON.stringify(r)).not.toMatch(/\+974|@example\.com/);
    expect(Object.keys(r).sort()).toEqual(
      [
        "agreedAt", "agreedFeeQar", "allowedItemConfirmed", "closeReason", "closedAt", "createdAt", "currentFeeQar",
        "customerId", "customerSummary", "declineReason", "deliveryMethod", "estimatedPriceQar", "instructions",
        "isSample", "item", "maxBudgetQar", "offerCount", "openOfferBy", "openOfferExpiresAt", "openOfferId",
        "participantIds", "status", "travelerId", "tripId", "tripSummary", "updatedAt",
      ].sort(),
    );
    const list = await offers(id);
    expect(list).toHaveLength(1);
    expect(list[0]).toMatchObject({ byUid: "cust", byRole: "customer", feeQar: 10, status: "open" });
    // An offer lives 24 hours (D1).
    expect((list[0].expiresAt as Timestamp).toMillis()).toBe(NOW.getTime() + 24 * HOUR);
    const audit = await db().collection("audit_log").where("type", "==", "request_status").get();
    expect(audit.docs.map((d) => d.data())).toEqual([
      expect.objectContaining({ requestId: id, from: null, to: "submitted", actor: "customer", feeQar: 10 }),
    ]);
    expect(JSON.stringify(audit.docs[0].data())).not.toContain("Starbucks");
  });

  it("an offer never lives past the trip's return time", async () => {
    const tripId = await publish("trav", { expectedReturnAt: NOW.getTime() + 5 * HOUR });
    const id = await ask("cust", tripId);
    expect(((await req(id)).openOfferExpiresAt as Timestamp).toMillis()).toBe(NOW.getTime() + 5 * HOUR);
  });

  it("refuses guests, users without a phone, without a profile, and suspended users", async () => {
    const tripId = await publish();
    await expectCode(createRequestHandler(call(null, reqInput(tripId)), NOW), "unauthenticated");
    await expectCode(createRequestHandler(call("nophone", reqInput(tripId)), NOW), "failed-precondition", "phone-required");
    await db().doc("users/cust2").delete();
    await expectCode(createRequestHandler(call("cust2", reqInput(tripId)), NOW), "failed-precondition", "profile-required");
    await db().doc("users/cust3").update({ isSuspended: true });
    await expectCode(createRequestHandler(call("cust3", reqInput(tripId)), NOW), "permission-denied", "account-suspended");
  });

  it("refuses the traveler's own trip, a missing trip, an ended trip and a delivery the trip does not offer", async () => {
    const tripId = await publish();
    await expectCode(createRequestHandler(call("trav", reqInput(tripId)), NOW), "failed-precondition", "own-trip");
    await expectCode(createRequestHandler(call("cust", reqInput("nope")), NOW), "not-found");
    await expectCode(
      createRequestHandler(call("cust", reqInput(tripId, { deliveryMethod: "deliverToCustomer" })), NOW),
      "invalid-argument",
      "invalid-deliveryMethod",
    );
    await cancelTripHandler(call("trav", { tripId }), NOW);
    await expectCode(createRequestHandler(call("cust", reqInput(tripId)), NOW), "failed-precondition", "trip-closed");
    const late = await publish("trav", { expectedReturnAt: NOW.getTime() + 3 * HOUR });
    await expectCode(
      createRequestHandler(call("cust", reqInput(late)), new Date(NOW.getTime() + 3 * HOUR)),
      "failed-precondition",
      "trip-closed",
    );
  });

  it("refuses a full trip", async () => {
    const tripId = await publish("trav", { capacity: { maxRequests: 1, smallItemsOnly: false, noFragile: false } });
    const id = await ask("cust", tripId);
    await accept("trav", id);
    await expectCode(createRequestHandler(call("cust2", reqInput(tripId)), NOW), "failed-precondition", "trip-full");
  });

  it("allows one open request per customer per trip", async () => {
    const tripId = await publish();
    await ask("cust", tripId);
    await expectCode(createRequestHandler(call("cust", reqInput(tripId)), NOW), "already-exists", "open-request-on-trip");
  });

  it("after a traveler decline the same customer cannot ask on that trip again; a system close does not block", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await declineRequestHandler(call("trav", { requestId: id }), NOW);
    await expectCode(createRequestHandler(call("cust", reqInput(tripId)), NOW), "failed-precondition", "declined-before");

    const other = await ask("cust2", tripId);
    await runRequestLifecycle(new Date(NOW.getTime() + 25 * HOUR));
    expect((await req(other)).status).toBe("expired");
    await expect(
      createRequestHandler(call("cust2", reqInput(tripId)), new Date(NOW.getTime() + 25 * HOUR)),
    ).resolves.toBeDefined();
  });

  it("caps open requests per customer at 10", async () => {
    for (let i = 0; i < REQUEST_LIMITS.maxOpenPerCustomer; i++) {
      await adminAuth().createUser({ uid: `t${i}`, phoneNumber: `+9745560000${i}` });
      await db().doc(`users/t${i}`).set(profile);
      await ask("cust", await publish(`t${i}`));
    }
    await expectCode(createRequestHandler(call("cust", reqInput(await publish())), NOW), "resource-exhausted", "open-requests-limit");
  });

  it("caps waiting requests per trip at 20", async () => {
    const tripId = await publish();
    for (let i = 0; i < REQUEST_LIMITS.maxWaitingPerTrip; i++) {
      await db().collection("trip_requests").add({ tripId, customerId: `x${i}`, travelerId: "trav", status: "submitted" });
    }
    await expectCode(createRequestHandler(call("cust", reqInput(tripId)), NOW), "resource-exhausted", "trip-waiting-limit");
  });

  it("refuses international trips", async () => {
    const tripId = await publish();
    await db().doc(`trips/${tripId}`).update({ isInternational: true });
    await expectCode(createRequestHandler(call("cust", reqInput(tripId)), NOW), "failed-precondition", "international-disabled");
  });

  it("is rate limited (20 a day): number 20 is allowed, 21 is not", async () => {
    const tripId = await publish();
    await db().doc("rate_limits/cust").set({ createRequest: { count: 19, startedAt: Timestamp.fromDate(NOW) } });
    await ask("cust", tripId);
    await cancelRequestHandler(call("cust", { requestId: (await db().collection("trip_requests").get()).docs[0].id }), NOW);
    await db().doc("rate_limits/cust").set({ createRequest: { count: 20, startedAt: Timestamp.fromDate(NOW) } });
    await expectCode(createRequestHandler(call("cust", reqInput(tripId)), NOW), "resource-exhausted", "rate-limited");
  });

  it("copies a checked photo from the upload slot to the request path", async () => {
    const tripId = await publish();
    await bucket()
      .file("request_uploads/cust/pending.jpg")
      .save(await jpegWithGps(), { contentType: "image/jpeg", metadata: { metadata: { firebaseStorageDownloadTokens: "slot-token" } } });
    // Real clock: the Storage emulator stamps timeCreated with real time.
    const now = new Date();
    const { requestId } = await createRequestHandler(call("cust", reqInput(tripId, { hasPhoto: true })), now);
    expect((await req(requestId)).item.imagePath).toBe(`request_photos/${requestId}.jpg`);
    const [copied] = await bucket().file(`request_photos/${requestId}.jpg`).exists();
    expect(copied).toBe(true);
    const [slotLeft] = await bucket().file("request_uploads/cust/pending.jpg").exists();
    expect(slotLeft).toBe(false);
    // The slot's download token is not carried over (no way around the rules).
    const [meta] = await bucket().file(`request_photos/${requestId}.jpg`).getMetadata();
    const token = meta.metadata?.firebaseStorageDownloadTokens;
    expect(token === undefined || token === null || token === "").toBe(true);
    // Phase 6 (D4, closes BLM-R-0020): re-encoded, EXIF and GPS removed.
    expect(await hasExif(await jpegWithGps())).toBe(true);
    const [stored] = await bucket().file(`request_photos/${requestId}.jpg`).download();
    expect(await hasExif(stored)).toBe(false);
    expect(stored.toString("latin1")).not.toContain("secret-owner");
  });

  it("refuses a picture larger than the pixel limit (decompression bomb)", async () => {
    const tripId = await publish();
    const sharp = (await import("sharp")).default;
    // 6000 x 5000 = 30 MP, a tiny file of one colour.
    const bomb = await sharp({ create: { width: 6000, height: 5000, channels: 3, background: "white" } })
      .jpeg({ quality: 10 })
      .toBuffer();
    expect(bomb.length).toBeLessThan(REQUEST_LIMITS.photoMaxBytes);
    await bucket().file("request_uploads/cust/pending.jpg").save(bomb, { contentType: "image/jpeg" });
    await expectCode(
      createRequestHandler(call("cust", reqInput(tripId, { hasPhoto: true })), new Date()),
      "invalid-argument",
      "invalid-photo",
    );
    expect((await db().collection("trip_requests").get()).size).toBe(0);
  });

  it("refuses a file that says JPEG but is not one", async () => {
    const tripId = await publish();
    await bucket()
      .file("request_uploads/cust/pending.jpg")
      .save(Buffer.from("<html><script>x</script></html>"), { contentType: "image/jpeg" });
    await expectCode(
      createRequestHandler(call("cust", reqInput(tripId, { hasPhoto: true })), new Date() /* real clock: Storage timeCreated */),
      "invalid-argument",
      "invalid-photo",
    );
  });

  it("refuses a missing photo, a wrong type, a too-big file and an old upload", async () => {
    const tripId = await publish();
    // Real clock: the Storage emulator stamps timeCreated with real time.
    const now = new Date();
    await expectCode(
      createRequestHandler(call("cust", reqInput(tripId, { hasPhoto: true })), now),
      "failed-precondition",
      "photo-missing",
    );
    const slot = bucket().file("request_uploads/cust/pending.jpg");
    await slot.save(Buffer.alloc(100), { contentType: "image/png" });
    await expectCode(createRequestHandler(call("cust", reqInput(tripId, { hasPhoto: true })), now), "invalid-argument", "invalid-photo");
    await slot.save(JPEG(REQUEST_LIMITS.photoMaxBytes + 1), { contentType: "image/jpeg" });
    await expectCode(createRequestHandler(call("cust", reqInput(tripId, { hasPhoto: true })), now), "invalid-argument", "invalid-photo");
    await slot.save(await realJpeg(), { contentType: "image/jpeg" });
    await expectCode(
      createRequestHandler(call("cust", reqInput(tripId, { hasPhoto: true })), new Date(now.getTime() + 25 * HOUR)),
      "invalid-argument",
      "invalid-photo",
    );
  });
});

// ------------------------------------------------------- negotiation

describe("negotiation (D2: making an offer approves it)", () => {
  it("customer 10, traveler counters 15, customer accepts 15: agreed at 15, trip count +1, history kept", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await counter("trav", id, 15);
    expect((await req(id)).status).toBe("negotiating");
    await expect(accept("cust", id)).resolves.toEqual({ status: "quote_accepted", agreedFeeQar: 15 });
    const r = await req(id);
    expect(r.status).toBe("quote_accepted");
    expect(r.agreedFeeQar).toBe(15);
    expect(r.openOfferId).toBeNull();
    expect(await accepted(tripId)).toBe(1);
    expect((await offers(id)).map((o) => [o.byRole, o.feeQar, o.status])).toEqual([
      ["customer", 10, "countered"],
      ["traveler", 15, "accepted"],
    ]);
  });

  it("the traveler accepting the customer's first offer agrees at once", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await accept("trav", id);
    expect((await req(id)).agreedFeeQar).toBe(10);
  });

  it("the offer maker can neither accept nor counter their own offer", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await expectCode(accept("cust", id), "failed-precondition", "own-offer");
    await expectCode(counter("cust", id, 12), "failed-precondition", "own-offer");
    await counter("trav", id, 15);
    await expectCode(accept("trav", id), "failed-precondition", "own-offer");
    expect((await req(id)).agreedFeeQar).toBeNull();
  });

  it("an expired offer cannot be accepted or countered", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const later = new Date(NOW.getTime() + 24 * HOUR);
    await expectCode(accept("trav", id, later), "failed-precondition", "offer-expired");
    await expectCode(counter("trav", id, 15, later), "failed-precondition", "offer-expired");
  });

  it("refuses an accept with a stale offer id or fee", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const firstOffer = (await req(id)).openOfferId as string;
    await counter("trav", id, 15);
    await expectCode(acceptOfferHandler(call("cust", { requestId: id, offerId: firstOffer, feeQar: 10 }), NOW), "aborted", "offer-changed");
    const { openOfferId } = await req(id);
    await expectCode(acceptOfferHandler(call("cust", { requestId: id, offerId: openOfferId, feeQar: 10 }), NOW), "aborted", "offer-changed");
    await expectCode(
      makeOfferHandler(call("cust", { requestId: id, feeQar: 12, replacesOfferId: firstOffer }), NOW),
      "aborted",
      "offer-changed",
    );
  });

  it("a second accept of the same offer changes nothing", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const r = await req(id);
    const data = { requestId: id, offerId: r.openOfferId, feeQar: 10 };
    await acceptOfferHandler(call("trav", data), NOW);
    await expect(acceptOfferHandler(call("trav", data), NOW)).resolves.toEqual({ status: "quote_accepted", agreedFeeQar: 10 });
    expect(await accepted(tripId)).toBe(1);
  });

  it("allows at most 10 offers per request", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    for (let i = 2; i <= REQUEST_LIMITS.maxOffersPerRequest; i++) {
      await counter(i % 2 === 0 ? "trav" : "cust", id, 10 + i);
    }
    expect((await req(id)).offerCount).toBe(10);
    await expectCode(counter("cust", id, 50), "resource-exhausted", "offers-limit");
    await expect(accept("cust", id)).resolves.toMatchObject({ status: "quote_accepted" });
  });

  it("offer notes are checked for contact details and length", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const { openOfferId } = await req(id);
    await expectCode(
      makeOfferHandler(call("trav", { requestId: id, feeQar: 15, replacesOfferId: openOfferId, note: "call me 55512345" }), NOW),
      "invalid-argument",
      "contact-info",
    );
    await expectCode(
      makeOfferHandler(call("trav", { requestId: id, feeQar: 15, replacesOfferId: openOfferId, note: "x".repeat(151) }), NOW),
      "invalid-argument",
      "invalid-note",
    );
    await makeOfferHandler(call("trav", { requestId: id, feeQar: 15, replacesOfferId: openOfferId, note: "Long queue there" }), NOW);
    expect((await offers(id))[1].note).toBe("Long queue there");
  });

  it("strangers, guests and suspended parties are refused on every action", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const { openOfferId } = await req(id);
    for (const [fn, data] of [
      [makeOfferHandler, { requestId: id, feeQar: 15, replacesOfferId: openOfferId }],
      [acceptOfferHandler, { requestId: id, offerId: openOfferId, feeQar: 10 }],
      [declineRequestHandler, { requestId: id }],
      [cancelRequestHandler, { requestId: id }],
      [markRequestSeenHandler, { requestId: id }],
    ] as const) {
      const handler = fn as (r: CallableRequest<unknown>, now?: Date) => Promise<unknown>;
      await expectCode(handler(call("cust2", data), NOW), "not-found", "request-not-found");
      await expectCode(handler(call(null, data), NOW), "unauthenticated");
    }
    await db().doc("users/trav").update({ isSuspended: true });
    await expectCode(accept("trav", id), "permission-denied", "account-suspended");
  });

  it("accept is refused when the other party is suspended or gone", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await db().doc("users/cust").update({ isSuspended: true });
    await expectCode(accept("trav", id), "failed-precondition", "other-unavailable");
    await expectCode(counter("trav", id, 15), "failed-precondition", "other-unavailable");
    await db().doc("users/cust").delete();
    await expectCode(accept("trav", id), "failed-precondition", "other-unavailable");
    await expectCode(counter("trav", id, 15), "failed-precondition", "other-unavailable");
  });

  it("accept is refused when the trip closed before the trip sync ran", async () => {
    for (const status of ["cancelled", "expired", "completed"]) {
      await clearAll();
      for (const [uid, phone] of [["trav", "+97455500001"], ["cust", "+97455500002"]]) {
        await adminAuth().createUser({ uid, phoneNumber: phone });
        await db().doc(`users/${uid}`).set(profile);
      }
      await db().doc("places/villaggio").set({ name: { ar: "ف", en: "V" }, category: "malls", areaId: "al_rayyan",
        areaName: { ar: "ر", en: "R" }, point: new GeoPoint(25.26, 51.44) });
      const tripId = await publish();
      const id = await ask("cust", tripId);
      await db().doc(`trips/${tripId}`).update({ status });
      await expectCode(accept("trav", id), "failed-precondition", "trip-closed");
      expect(await accepted(tripId)).toBe(0);
    }
  });

  it.each(["status", "agreedFeeQar", "byUid"])("action input refuses the extra key %s", async (key) => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const { openOfferId } = await req(id);
    await expectCode(
      acceptOfferHandler(call("trav", { requestId: id, offerId: openOfferId, feeQar: 10, [key]: 1 }), NOW),
      "invalid-argument",
      `invalid-${key}`,
    );
  });
});

// ------------------------------------------------------- other moves

describe("decline, cancel, seen", () => {
  it("only the traveler declines, with an optional reason from the list", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await expectCode(declineRequestHandler(call("cust", { requestId: id }), NOW), "permission-denied", "traveler-only");
    await expectCode(declineRequestHandler(call("trav", { requestId: id, reason: "rude" }), NOW), "invalid-argument");
    await declineRequestHandler(call("trav", { requestId: id, reason: "item_not_found" }), NOW);
    const r = await req(id);
    expect(r).toMatchObject({ status: "rejected", closeReason: "declined", declineReason: "item_not_found", openOfferId: null });
    expect((await offers(id))[0].status).toBe("closed");
    await expect(declineRequestHandler(call("trav", { requestId: id }), NOW)).resolves.toEqual({ status: "rejected" });
    await expectCode(accept("trav", id), "failed-precondition", "not-open");
  });

  it("the customer cancels an open request; the traveler cannot", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await expectCode(cancelRequestHandler(call("trav", { requestId: id }), NOW), "permission-denied", "customer-only");
    await cancelRequestHandler(call("cust", { requestId: id }), NOW);
    expect(await req(id)).toMatchObject({ status: "cancelled", closeReason: "by_customer" });
    await expect(cancelRequestHandler(call("cust", { requestId: id }), NOW)).resolves.toEqual({ status: "cancelled" });
  });

  it.each(["cust", "trav"])("%s can cancel an agreed request and the trip gets its place back", async (who) => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await accept("trav", id);
    expect(await accepted(tripId)).toBe(1);
    await expectCode(cancelRequestHandler(call(who, { requestId: id }), NOW), "failed-precondition", "use-order");
    await cancelAgreed(who, id);
    expect(await req(id)).toMatchObject({
      status: "cancelled",
      closeReason: who === "cust" ? "by_customer" : "by_traveler",
      agreedFeeQar: 10,
    });
    expect(await accepted(tripId)).toBe(0);
  });

  it.each(["quote_accepted", "rejected", "expired"])("no offer, accept or decline on a %s request", async (status) => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const { openOfferId } = await req(id);
    if (status === "quote_accepted") await accept("trav", id);
    if (status === "rejected") await declineRequestHandler(call("trav", { requestId: id }), NOW);
    if (status === "expired") await runRequestLifecycle(new Date(NOW.getTime() + 25 * HOUR));
    expect((await req(id)).status).toBe(status);
    await expectCode(
      makeOfferHandler(call("cust", { requestId: id, feeQar: 20, replacesOfferId: openOfferId }), NOW),
      "failed-precondition",
      "not-open",
    );
    if (status !== "quote_accepted") {
      await expectCode(
        acceptOfferHandler(call("trav", { requestId: id, offerId: openOfferId, feeQar: 10 }), NOW),
        "failed-precondition",
        "not-open",
      );
    }
    if (status === "rejected") {
      // A repeated decline does nothing the second time.
      await expect(declineRequestHandler(call("trav", { requestId: id }), NOW)).resolves.toEqual({ status: "rejected" });
    } else {
      await expectCode(declineRequestHandler(call("trav", { requestId: id }), NOW), "failed-precondition", "not-open");
    }
  });

  it("every move is written to the audit log, without item text", async () => {
    const tripId = await publish();
    const a = await ask("cust", tripId);
    await counter("trav", a, 15);
    await accept("cust", a);
    await cancelAgreed("trav", a);
    const b = await ask("cust2", tripId);
    await declineRequestHandler(call("trav", { requestId: b }), NOW);
    const c = await ask("cust3", tripId);
    await runRequestLifecycle(new Date(NOW.getTime() + 25 * HOUR));
    const snap = await db().collection("audit_log").where("type", "==", "request_status").get();
    const moves = snap.docs
      .map((d) => d.data())
      .map((e) => `${String(e.requestId)}:${String(e.from)}>${String(e.to)}:${String(e.actor)}`)
      .sort();
    expect(moves).toEqual(
      [
        `${a}:null>submitted:customer`,
        `${a}:submitted>negotiating:traveler`,
        `${a}:negotiating>quote_accepted:customer`,
        `${b}:null>submitted:customer`,
        `${b}:submitted>rejected:traveler`,
        `${c}:null>submitted:customer`,
        `${c}:submitted>expired:system`,
      ].sort(),
    );
    const agreed = snap.docs.map((d) => d.data()).find((e) => e.to === "quote_accepted");
    expect(agreed?.feeQar).toBe(15);
    expect(JSON.stringify(snap.docs.map((d) => d.data()))).not.toMatch(/Starbucks|latte|sugar/);
  });

  it("decline and cancel still work when the open offer document is missing", async () => {
    const tripId = await publish();
    const a = await ask("cust", tripId);
    await db().doc(`trip_requests/${a}/offers/${String((await req(a)).openOfferId)}`).delete();
    await declineRequestHandler(call("trav", { requestId: a }), NOW);
    expect((await req(a)).status).toBe("rejected");
    const b = await ask("cust2", tripId);
    await db().doc(`trip_requests/${b}/offers/${String((await req(b)).openOfferId)}`).delete();
    await cancelRequestHandler(call("cust2", { requestId: b }), NOW);
    expect((await req(b)).status).toBe("cancelled");
  });

  it("final states have no way back", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await cancelRequestHandler(call("cust", { requestId: id }), NOW);
    await expectCode(declineRequestHandler(call("trav", { requestId: id }), NOW), "failed-precondition", "not-open");
    await expectCode(cancelRequestHandler(call("trav", { requestId: id }), NOW), "failed-precondition", "not-cancellable");
    await expectCode(accept("trav", id), "failed-precondition");
  });

  it("the traveler opening a request moves it to reviewing once; the customer does not", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await expect(markRequestSeenHandler(call("cust", { requestId: id }), NOW)).resolves.toEqual({ status: "submitted" });
    await expect(markRequestSeenHandler(call("trav", { requestId: id }), NOW)).resolves.toEqual({ status: "reviewing" });
    await expect(markRequestSeenHandler(call("trav", { requestId: id }), NOW)).resolves.toEqual({ status: "reviewing" });
    await accept("trav", id);
    expect((await req(id)).status).toBe("quote_accepted");
  });
});

// ----------------------------------------------------------- capacity

describe("capacity (SPEC 22-E)", () => {
  it("when the trip fills up, its other open requests close as trip_full", async () => {
    const tripId = await publish("trav", { capacity: { maxRequests: 1, smallItemsOnly: false, noFragile: false } });
    const a = await ask("cust", tripId);
    const b = await ask("cust2", tripId);
    await accept("trav", a);
    expect(await req(b)).toMatchObject({ status: "rejected", closeReason: "trip_full", openOfferId: null });
    expect((await offers(b))[0].status).toBe("closed");
    // trip_full is a system close: it does not block a new request later.
    await cancelAgreed("cust", a);
    await expect(ask("cust2", tripId)).resolves.toBeTypeOf("string");
  });

  it("two accepts racing for the last place: exactly one wins", async () => {
    const tripId = await publish("trav", { capacity: { maxRequests: 1, smallItemsOnly: false, noFragile: false } });
    const a = await ask("cust", tripId);
    const b = await ask("cust2", tripId);
    const results = await Promise.allSettled([accept("trav", a), accept("trav", b)]);
    expect(results.filter((r) => r.status === "fulfilled")).toHaveLength(1);
    expect(await accepted(tripId)).toBe(1);
    const statuses = [(await req(a)).status, (await req(b)).status].sort();
    expect(statuses).toEqual(["quote_accepted", "rejected"]);
  });

  it("accept and cancel at the same time: the request ends in one consistent state", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await Promise.allSettled([accept("trav", id), cancelRequestHandler(call("cust", { requestId: id }), NOW)]);
    const r = await req(id);
    expect(["quote_accepted", "cancelled"]).toContain(r.status);
    expect(await accepted(tripId)).toBe(r.status === "quote_accepted" ? 1 : 0);
  });

  it("an accepted request blocks editing the trip (Phase 4 rule)", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await accept("trav", id);
    await expectCode(updateTripHandler(call("trav", { tripId, ...tripInput({ minServiceFeeQar: 20 }) }), NOW), "failed-precondition", "has-commitments");
  });
});

// -------------------------------------------------------- scheduled job

describe("request job", () => {
  it("expires open requests whose offer expired, keeps the history, and is safe to run twice", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const agreed = await ask("cust2", tripId);
    await accept("trav", agreed);
    expect((await runRequestLifecycle(new Date(NOW.getTime() + 23 * HOUR))).expired).toBe(0);
    const later = new Date(NOW.getTime() + 24 * HOUR);
    expect((await runRequestLifecycle(later)).expired).toBe(1);
    expect(await req(id)).toMatchObject({ status: "expired", closeReason: "offer_expired" });
    expect((await offers(id))[0].status).toBe("expired");
    expect((await req(agreed)).status).toBe("quote_accepted");
    expect((await runRequestLifecycle(later)).expired).toBe(0);
  });

  it("the job and a counter-offer at the same moment do not both win", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const at = new Date(NOW.getTime() + 24 * HOUR - 1);
    await Promise.allSettled([counter("trav", id, 15, at), runRequestLifecycle(new Date(NOW.getTime() + 24 * HOUR))]);
    const r = await req(id);
    const list = await offers(id);
    if (r.status === "negotiating") {
      expect(list.map((o) => o.status)).toEqual(["countered", "open"]);
    } else {
      expect(r.status).toBe("expired");
      expect(list.map((o) => o.status)).toEqual(["expired"]);
    }
  });

  it("the job and an accept at the same moment end in one consistent state", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    const at = new Date(NOW.getTime() + 24 * HOUR - 1);
    await Promise.allSettled([accept("trav", id, at), runRequestLifecycle(new Date(NOW.getTime() + 24 * HOUR))]);
    const r = await req(id);
    const list = await offers(id);
    if (r.status === "quote_accepted") {
      expect(await accepted(tripId)).toBe(1);
      expect(list.map((o) => o.status)).toEqual(["accepted"]);
    } else {
      expect(r.status).toBe("expired");
      expect(await accepted(tripId)).toBe(0);
      expect(list.map((o) => o.status)).toEqual(["expired"]);
    }
  });

  it("a request with a missing or closed offer document still expires and never stops the job", async () => {
    const tripId = await publish();
    const broken = await ask("cust", tripId);
    await db().doc(`trip_requests/${broken}/offers/${String((await req(broken)).openOfferId)}`).delete();
    const ok = await ask("cust2", tripId);
    // Page size 1: the broken request comes first and must not block the next.
    const result = await runRequestLifecycle(new Date(NOW.getTime() + 25 * HOUR), 1);
    expect(result.expired).toBe(2);
    expect((await req(broken)).status).toBe("expired");
    expect((await req(ok)).status).toBe("expired");
  });

  it("removes upload slots older than a day", async () => {
    await bucket().file("request_uploads/cust/pending.jpg").save(Buffer.alloc(10), { contentType: "image/jpeg" });
    // Real clock: the Storage emulator stamps timeCreated with real time.
    expect((await runRequestLifecycle(new Date())).slotsCleared).toBe(0);
    expect((await runRequestLifecycle(new Date(Date.now() + 25 * HOUR))).slotsCleared).toBe(1);
  });
});

// ------------------------------------------------------- trip sync

describe("trip -> requests", () => {
  it("a cancelled trip cancels open and agreed requests", async () => {
    const tripId = await publish();
    const open = await ask("cust", tripId);
    const agreed = await ask("cust2", tripId);
    await accept("trav", agreed);
    await cancelTripHandler(call("trav", { tripId }), NOW);
    expect(await syncTripRequests(tripId)).toBe(2);
    expect(await req(open)).toMatchObject({ status: "cancelled", closeReason: "trip_cancelled" });
    expect(await req(agreed)).toMatchObject({ status: "cancelled", closeReason: "trip_cancelled", agreedFeeQar: 10 });
  });

  it("an expired or completed trip expires open requests but keeps agreed ones (their orders carry on)", async () => {
    const tripId = await publish();
    const open = await ask("cust", tripId);
    const agreed = await ask("cust2", tripId);
    await accept("trav", agreed);
    await db().doc(`trips/${tripId}`).update({ status: "expired" });
    await syncTripRequests(tripId);
    expect(await req(open)).toMatchObject({ status: "expired", closeReason: "trip_closed" });
    expect((await req(agreed)).status).toBe("quote_accepted");
  });

  it("a visible trip with room changes nothing", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    expect(await syncTripRequests(tripId)).toBe(0);
    expect((await req(id)).status).toBe("submitted");
  });
});

// ----------------------------------------------------- profile sync

describe("profile -> requests", () => {
  it("suspension cancels the user's open and agreed requests on both sides and frees the place", async () => {
    const tripId = await publish();
    const open = await ask("cust", tripId);
    const agreed = await ask("cust2", tripId);
    await accept("trav", agreed);
    await db().doc("users/trav").update({ isSuspended: true });
    const result = await syncUserRequests("trav", { ...profile, displayName: "Tariq" }, { ...profile, displayName: "Tariq", isSuspended: true });
    expect(result.cancelled).toBe(2);
    expect(await req(open)).toMatchObject({ status: "cancelled", closeReason: "closed" });
    expect(await req(agreed)).toMatchObject({ status: "cancelled", closeReason: "closed" });
    // The other person sees the neutral "closed"; the cause is in audit_log only.
    const log = await db().collection("audit_log").where("requestId", "==", open).where("to", "==", "cancelled").get();
    expect(log.docs.map((d) => d.get("reason"))).toEqual(["suspended"]);
    expect(await accepted(tripId)).toBe(0);
  });

  it("a name change refreshes the copies on live requests", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await db().doc("users/cust").update({ displayName: "Carol B" });
    await db().doc("users/trav").update({ displayName: "Tariq K" });
    await syncUserRequests("cust", { ...profile, displayName: "Carol" }, { ...profile, displayName: "Carol B" });
    await syncUserRequests("trav", { ...profile, displayName: "Tariq" }, { ...profile, displayName: "Tariq K" });
    const r = await req(id);
    expect(r.customerSummary.displayName).toBe("Carol B");
    expect(r.tripSummary.traveler.displayName).toBe("Tariq K");
  });
});

// ------------------------------------------------- account deletion

describe("account deletion scrubs requests", () => {
  it("a deleted customer: live requests cancelled, place freed, name, text, notes and photo removed", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await counter("trav", id, 15);
    await counter("cust", id, 12);
    await db().doc(`trip_requests/${id}/offers/${(await req(id)).openOfferId as string}`).update({ note: "Thanks" });
    await accept("trav", id);
    await db().doc(`trip_requests/${id}`).update({ "item.imagePath": `request_photos/${id}.jpg` });
    await bucket().file(`request_photos/${id}.jpg`).save(Buffer.alloc(10), { contentType: "image/jpeg" });
    await bucket().file("request_uploads/cust/pending.jpg").save(Buffer.alloc(10), { contentType: "image/jpeg" });

    await deleteMyAccountHandler(call("cust"));
    const r = await req(id);
    expect(r.status).toBe("cancelled");
    expect(r.closeReason).toBe("account_deleted");
    expect(r.customerSummary).toMatchObject({ displayName: null, photoPath: null, deleted: true });
    expect(r.item).toMatchObject({ name: null, description: null, brand: null, url: null, imagePath: null });
    expect(r.instructions).toBeNull();
    expect(r.agreedFeeQar).toBe(12);
    expect(JSON.stringify(r)).not.toMatch(/Carol|Starbucks|sugar/);
    expect((await offers(id)).every((o) => o.byUid !== "cust" || o.note === null)).toBe(true);
    expect(await accepted(tripId)).toBe(0);
    expect((await bucket().file(`request_photos/${id}.jpg`).exists())[0]).toBe(false);
    expect((await bucket().file("request_uploads/cust/pending.jpg").exists())[0]).toBe(false);
  });

  it("a deleted traveler: requests cancelled and the traveler's name removed; trips deleted", async () => {
    const tripId = await publish();
    const id = await ask("cust", tripId);
    await deleteMyAccountHandler(call("trav"));
    const r = await req(id);
    expect(r).toMatchObject({ status: "cancelled", closeReason: "account_deleted" });
    expect(r.tripSummary.traveler).toMatchObject({ displayName: null, deleted: true });
    expect(r.item.name).toBe("Starbucks coffee"); // the customer's own text stays for the customer
    expect((await db().doc(`trips/${tripId}`).get()).exists).toBe(false);
  });

  it("finished requests are scrubbed too, in pages", async () => {
    for (let i = 0; i < 5; i++) {
      await db().collection("trip_requests").add({
        tripId: "x",
        customerId: "cust",
        travelerId: "trav",
        status: "expired",
        item: { name: `Thing ${i}` },
        customerSummary: { displayName: "Carol" },
      });
    }
    expect(await deleteRequestData("cust", 2)).toBe(5);
    const left = await db().collection("trip_requests").where("customerId", "==", "cust").get();
    expect(left.docs.every((d) => d.get("item.name") === null && d.get("customerSummary.deleted") === true)).toBe(true);
  });
});
