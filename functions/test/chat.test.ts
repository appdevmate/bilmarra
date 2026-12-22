/* eslint-disable @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-return,
   @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-argument --
   Firestore test data is untyped. */
/**
 * Phase 6: chat (sendMessage, markConversationRead, sharePhone,
 * stopSharingPhone, blockUser, unblockUser, conversation reports, profile
 * photos, account deletion). Runs against the Firestore, Auth and Storage
 * emulators. Plan v2.1 section 7; exit check section 7a.
 */
import { randomUUID } from "node:crypto";

import { GeoPoint, Timestamp } from "firebase-admin/firestore";
import type { CallableRequest } from "firebase-functions/https";
import { afterAll, beforeEach, describe, expect, it } from "vitest";

import { deleteMyAccountHandler } from "../src/account";
import {
  blockUserHandler,
  markConversationReadHandler,
  parseSendMessageInput,
  sendMessageHandler,
  sharePhoneHandler,
  stopSharingPhoneHandler,
  unblockUserHandler,
} from "../src/chat";
import { CHAT_LIMITS, RATE_LIMITS } from "../src/config";
import { reportContentHandler } from "../src/discovery";
import { adminAuth, bucket, db } from "../src/firebase";
import { cancelOrderHandler } from "../src/orders";
import { setProfilePhotoHandler } from "../src/profile";
import {
  acceptOfferHandler,
  cancelRequestHandler,
  createRequestHandler,
  declineRequestHandler,
  runRequestLifecycle,
  syncTripRequests,
  syncUserRequests,
} from "../src/requests";
import { cancelTripHandler, publishTripHandler } from "../src/trips";
import { hasExif, jpegWithGps, realJpeg } from "./helpers/images";

const HOUR = 3600_000;
const NOW = new Date("2027-01-10T09:00:00Z");
const PHONES: Record<string, string> = { trav: "+97455500001", cust: "+97455500002", cust2: "+97455500003" };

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
  ratingAvg: 0,
  ratingCount: 0,
  completedOrders: 0,
  isSuspended: false,
};

async function clearAll(): Promise<void> {
  const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  if (!host) throw new Error("Run with the Firebase emulators (FIRESTORE_EMULATOR_HOST missing)");
  await fetch(`http://${host}/emulator/v1/projects/${projectId}/databases/(default)/documents`, { method: "DELETE" });
  const { users } = await adminAuth().listUsers();
  if (users.length > 0) await adminAuth().deleteUsers(users.map((u) => u.uid));
  for (const prefix of ["request_", "chat_", "avatar_", "users/"]) {
    await bucket().deleteFiles({ prefix }).catch(() => undefined);
  }
}

async function expectCode(promise: Promise<unknown>, code: string, message?: string): Promise<void> {
  await expect(promise).rejects.toMatchObject(message ? { code, message } : { code });
}

async function publish(uid = "trav", maxRequests = 3): Promise<string> {
  const { tripId } = await publishTripHandler(
    call(uid, {
      placeId: "villaggio",
      category: "malls",
      departureAt: NOW.getTime() + 2 * HOUR,
      expectedReturnAt: NOW.getTime() + 30 * HOUR,
      startAreaId: "doha",
      deliveryMethods: ["meetPublic"],
      capacity: { maxRequests, smallItemsOnly: true, noFragile: false, maxWeightKg: 5 },
      minServiceFeeQar: 10,
      notes: null,
    }),
    NOW,
  );
  return tripId;
}

async function ask(uid: string, tripId: string): Promise<string> {
  const { requestId } = await createRequestHandler(
    call(uid, {
      tripId,
      itemName: "Starbucks coffee",
      description: null,
      quantity: 1,
      estimatedPriceQar: 20,
      maxBudgetQar: 30,
      suggestedFeeQar: 10,
      productUrl: null,
      brand: null,
      altAllowed: true,
      deliveryMethod: "meetPublic",
      instructions: null,
      allowedItemConfirmed: true,
    }),
    NOW,
  );
  return requestId;
}

async function agree(requestId: string): Promise<void> {
  const r = (await db().doc(`trip_requests/${requestId}`).get()).data()!;
  await acceptOfferHandler(call("trav", { requestId, offerId: r.openOfferId, feeQar: r.currentFeeQar }), NOW);
}

/** Cancels the order of an agreed request (Phase 7: cancelOrder). */
async function cancelAgreed(uid: string, requestId: string): Promise<void> {
  const from = String((await db().doc(`orders/${requestId}`).get()).get("status"));
  await cancelOrderHandler(call(uid, { orderId: requestId, fromStatus: from, reason: "other" }), NOW);
}

async function send(
  uid: string,
  requestId: string,
  text: string | null = "Hello",
  extra: Record<string, unknown> = {},
  now = NOW,
): Promise<{ messageId: string }> {
  return sendMessageHandler(call(uid, { requestId, clientMessageId: randomUUID(), kind: "text", text, ...extra }), now);
}

async function conv(id: string): Promise<FirebaseFirestore.DocumentData> {
  return (await db().doc(`conversations/${id}`).get()).data()!;
}

async function messages(id: string): Promise<FirebaseFirestore.DocumentData[]> {
  const snap = await db().collection(`conversations/${id}/messages`).orderBy("createdAt").get();
  return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
}

async function chatState(uid: string): Promise<FirebaseFirestore.DocumentData | undefined> {
  return (await db().doc(`chat_state/${uid}`).get()).data();
}

/** Every text field of a collection, as one string (to look for numbers). */
async function dump(path: string): Promise<string> {
  const snap = await db().collection(path).get();
  return JSON.stringify(snap.docs.map((d) => d.data()));
}

beforeEach(async () => {
  await clearAll();
  const people: [string, string][] = [
    ["trav", "Tariq"],
    ["cust", "Carol"],
    ["cust2", "Dina"],
    ["stranger", "Sam"],
  ];
  for (const [uid, name] of people) {
    await adminAuth().createUser({ uid, email: `${uid}@example.com`, ...(PHONES[uid] ? { phoneNumber: PHONES[uid] } : {}) });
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

// ------------------------------------------------------------ input

describe("message input (D2 limits)", () => {
  const base = { requestId: "r1", clientMessageId: randomUUID(), kind: "text" };

  it("accepts text and cleans spaces; keeps line breaks", () => {
    expect(parseSendMessageInput({ ...base, text: "  Hi   there\nSee you  " }).text).toBe("Hi there\nSee you");
  });

  it.each([
    ["empty text", { text: "   " }, "invalid-text"],
    ["text too long", { text: "x".repeat(CHAT_LIMITS.textMax + 1) }, "invalid-text"],
    ["caption too long", { kind: "photo", text: "x".repeat(CHAT_LIMITS.captionMax + 1) }, "invalid-text"],
    ["unknown kind", { kind: "phone" }, "invalid-kind"],
    ["bad client id", { clientMessageId: "abc" }, "invalid-clientMessageId"],
    ["server key", { senderId: "x" }, "invalid-senderId"],
    ["a path from the app", { photoPath: "chat_photos/r1/x.jpg" }, "invalid-photoPath"],
    ["a phone number", { text: "call me 5551 2345" }, "contact-info"],
    ["an Arabic-digit number", { text: "رقمي ٥٥٥١٢٣٤٥" }, "contact-info"],
    ["an email", { text: "me@mail.com" }, "contact-info"],
    ["a link", { text: "see www.shop.qa" }, "contact-info"],
  ])("refuses %s", (_name, extra, message) => {
    expect(() => parseSendMessageInput({ ...base, ...extra })).toThrow(message);
  });

  it("accepts exactly the text limit and a photo with no caption", () => {
    expect(parseSendMessageInput({ ...base, text: "x".repeat(CHAT_LIMITS.textMax) }).text).toHaveLength(CHAT_LIMITS.textMax);
    expect(parseSendMessageInput({ ...base, kind: "photo", text: null }).text).toBeNull();
  });
});

// ------------------------------------------------------------ chat open

describe("conversation (D1: open from the moment the request is sent)", () => {
  it("createRequest makes an empty, open conversation for the two people", async () => {
    const id = await ask("cust", await publish());
    const c = await conv(id);
    expect(c.state).toBe("open");
    expect(c.participantIds).toEqual(["cust", "trav"]);
    expect(c.unread).toEqual({ cust: 0, trav: 0 });
    expect(c.phoneShared).toEqual({ cust: false, trav: false });
    expect(c.lastMessage).toBeNull();
  });

  it("both people send; unread counts, totals and the preview follow", async () => {
    const id = await ask("cust", await publish());
    await send("cust", id, "Hi, is the large size OK?");
    await send("cust", id, "Thanks");
    await send("trav", id, "Yes");
    const c = await conv(id);
    expect(c.unread).toEqual({ cust: 1, trav: 2 });
    expect(c.lastMessage).toEqual({ preview: "Yes", kind: "text", senderId: "trav" });
    expect((await chatState("trav"))?.unreadTotal).toBe(2);
    expect((await chatState("trav"))?.unreadBy).toEqual({ [id]: 2 });
    expect((await messages(id)).map((m) => [m.senderId, m.text])).toEqual([
      ["cust", "Hi, is the large size OK?"],
      ["cust", "Thanks"],
      ["trav", "Yes"],
    ]);
  });

  it("long text gives a short preview", async () => {
    const id = await ask("cust", await publish());
    await send("cust", id, "a".repeat(500));
    expect((await conv(id)).lastMessage.preview).toHaveLength(CHAT_LIMITS.previewMax);
  });

  it("the same client id sends once (retry, double tap)", async () => {
    const id = await ask("cust", await publish());
    const clientMessageId = randomUUID();
    const data = { requestId: id, clientMessageId, kind: "text", text: "Once" };
    const [a, b] = await Promise.all([
      sendMessageHandler(call("cust", data), NOW),
      sendMessageHandler(call("cust", data), NOW),
    ]);
    expect(a.messageId).toBe(`cust_${clientMessageId}`);
    expect(b.messageId).toBe(a.messageId);
    expect(await messages(id)).toHaveLength(1);
    expect((await conv(id)).unread.trav).toBe(1);
  });

  it("two people sending at once: counts stay right", async () => {
    const id = await ask("cust", await publish());
    await Promise.all([send("cust", id, "a"), send("trav", id, "b"), send("cust", id, "c"), send("trav", id, "d")]);
    const c = await conv(id);
    expect(c.unread).toEqual({ cust: 2, trav: 2 });
    expect((await chatState("cust"))?.unreadTotal).toBe(2);
    expect((await chatState("trav"))?.unreadTotal).toBe(2);
  });

  it("a stranger, a missing request and a guest get the same not-found / sign-in errors", async () => {
    const id = await ask("cust", await publish());
    await expectCode(send("stranger", id), "not-found", "request-not-found");
    await expectCode(send("stranger", "nope"), "not-found", "request-not-found");
    await expectCode(send("cust", "nope"), "not-found", "request-not-found");
    await expectCode(sendMessageHandler(call(null, { requestId: id, clientMessageId: randomUUID(), kind: "text", text: "x" })), "unauthenticated");
    await expectCode(markConversationReadHandler(call("stranger", { requestId: id }), NOW), "not-found", "request-not-found");
    await expectCode(sharePhoneHandler(call("stranger", { requestId: id }), NOW), "not-found", "request-not-found");
    await expectCode(blockUserHandler(call("stranger", { requestId: id }), NOW), "not-found", "request-not-found");
  });

  it("a suspended person cannot send", async () => {
    const id = await ask("cust", await publish());
    await db().doc("users/cust").update({ isSuspended: true });
    await expectCode(send("cust", id), "permission-denied", "account-suspended");
  });

  it("a request made before Phase 6 gets its conversation on the first message", async () => {
    const id = await ask("cust", await publish());
    await db().doc(`conversations/${id}`).delete();
    await send("trav", id, "Hello from before");
    const c = await conv(id);
    expect(c.state).toBe("open");
    expect(c.unread.cust).toBe(1);
  });

  it("rate limit: 20 messages a minute", async () => {
    const id = await ask("cust", await publish());
    for (let i = 0; i < RATE_LIMITS.sendMessage_min.max; i++) await send("cust", id, `m${i}`);
    await expectCode(send("cust", id, "one more"), "resource-exhausted", "rate-limited");
    await expect(send("cust", id, "a minute later", {}, new Date(NOW.getTime() + 61_000))).resolves.toBeDefined();
  });
});

// -------------------------------------------------- read-only on close

describe("every close path makes the chat read-only and removes shared numbers", () => {
  async function agreedWithNumbers(): Promise<string> {
    const id = await ask("cust", await publish());
    await agree(id);
    await sharePhoneHandler(call("cust", { requestId: id }), NOW);
    await sharePhoneHandler(call("trav", { requestId: id }), NOW);
    expect((await db().collection(`conversations/${id}/shared_phones`).get()).size).toBe(2);
    return id;
  }

  async function expectClosed(id: string): Promise<void> {
    const c = await conv(id);
    expect(c.state).toBe("read_only");
    expect(c.closedReason).toBe("closed");
    expect(c.phoneShared).toEqual({ cust: false, trav: false });
    expect((await db().collection(`conversations/${id}/shared_phones`).get()).size).toBe(0);
    await expectCode(send("cust", id, "still there?"), "failed-precondition", "chat-closed");
    await expectCode(send("trav", id, "still there?"), "failed-precondition", "chat-closed");
  }

  it("decline", async () => {
    const id = await ask("cust", await publish());
    await declineRequestHandler(call("trav", { requestId: id }), NOW);
    await expectClosed(id);
  });

  it("customer cancels an open request", async () => {
    const id = await ask("cust", await publish());
    await cancelRequestHandler(call("cust", { requestId: id }), NOW);
    await expectClosed(id);
  });

  it("either side cancels an agreed request", async () => {
    const id = await agreedWithNumbers();
    await cancelAgreed("trav", id);
    await expectClosed(id);
  });

  it("the offer expires (scheduled job)", async () => {
    const id = await ask("cust", await publish());
    await runRequestLifecycle(new Date(NOW.getTime() + 25 * HOUR));
    await expectClosed(id);
  });

  it("the trip fills up (other open requests close)", async () => {
    const tripId = await publish("trav", 1);
    const first = await ask("cust", tripId);
    const second = await ask("cust2", tripId);
    await agree(first);
    expect((await conv(first)).state).toBe("open");
    const c = await conv(second);
    expect(c.state).toBe("read_only");
    expect(c.closedReason).toBe("closed");
    await expectCode(send("cust2", second, "still there?"), "failed-precondition", "chat-closed");
  });

  it("the traveler cancels the trip", async () => {
    const id = await agreedWithNumbers();
    const tripId = String((await db().doc(`trip_requests/${id}`).get()).get("tripId"));
    await cancelTripHandler(call("trav", { tripId }), NOW);
    await syncTripRequests(tripId); // the onTripWritten trigger in production
    await expectClosed(id);
  });

  it("suspension", async () => {
    const id = await agreedWithNumbers();
    const before = (await db().doc("users/cust").get()).data();
    await db().doc("users/cust").update({ isSuspended: true });
    await syncUserRequests("cust", before, (await db().doc("users/cust").get()).data());
    await db().doc("users/cust").update({ isSuspended: false });
    await expectClosed(id);
  });

  it("an agreed request stays open for the order (Phase 7)", async () => {
    const id = await ask("cust", await publish());
    await agree(id);
    await expect(send("trav", id, "Bought it")).resolves.toBeDefined();
  });
});

// ------------------------------------------------------- read receipts

describe("markConversationRead (read receipts)", () => {
  it("clears the caller's unread count and total, sets lastReadAt", async () => {
    const tripId = await publish();
    const a = await ask("cust", tripId);
    const b = await ask("cust2", tripId);
    await send("cust", a, "1");
    await send("cust", a, "2");
    await send("cust2", b, "3");
    expect((await chatState("trav"))?.unreadTotal).toBe(3);
    await markConversationReadHandler(call("trav", { requestId: a }), NOW);
    const c = await conv(a);
    expect(c.unread.trav).toBe(0);
    expect(c.lastReadAt.trav).not.toBeNull();
    expect(c.lastReadAt.cust).toBeNull();
    const state = await chatState("trav");
    expect(state?.unreadTotal).toBe(1);
    expect(state?.unreadBy).toEqual({ [b]: 1 });
  });

  it("does nothing when nothing is unread, and works on a closed chat", async () => {
    const id = await ask("cust", await publish());
    await markConversationReadHandler(call("trav", { requestId: id }), NOW);
    expect((await conv(id)).lastReadAt.trav).toBeNull();
    await send("cust", id, "Hi");
    await cancelRequestHandler(call("cust", { requestId: id }), NOW);
    await markConversationReadHandler(call("trav", { requestId: id }), NOW);
    expect((await conv(id)).unread.trav).toBe(0);
  });
});

// ------------------------------------------------------ phone sharing

describe("Share my number (exit check: shared only by its owner)", () => {
  it("only after the fee is agreed", async () => {
    const id = await ask("cust", await publish());
    await expectCode(sharePhoneHandler(call("cust", { requestId: id }), NOW), "failed-precondition", "not-agreed");
  });

  it("shares the caller's own number from the server; input cannot name a number or a person", async () => {
    const id = await ask("cust", await publish());
    await agree(id);
    await expectCode(sharePhoneHandler(call("cust", { requestId: id, phone: "+97400000000" }), NOW), "invalid-argument", "invalid-phone");
    await expectCode(sharePhoneHandler(call("cust", { requestId: id, uid: "trav" }), NOW), "invalid-argument", "invalid-uid");
    await sharePhoneHandler(call("cust", { requestId: id }), NOW);
    const shared = await db().collection(`conversations/${id}/shared_phones`).get();
    expect(shared.docs.map((d) => [d.id, d.get("phone")])).toEqual([["cust", PHONES.cust]]);
    expect((await conv(id)).phoneShared).toEqual({ cust: true, trav: false });
    // The traveler's number is not shared by the customer's tap.
    expect((await db().doc(`conversations/${id}/shared_phones/trav`).get()).exists).toBe(false);
    // A second tap does nothing.
    await sharePhoneHandler(call("cust", { requestId: id }), NOW);
    expect((await messages(id)).filter((m) => m.kind === "phone")).toHaveLength(1);
  });

  it("the number is never in a message, the preview, audit_log or a report", async () => {
    const id = await ask("cust", await publish());
    await agree(id);
    await sharePhoneHandler(call("cust", { requestId: id }), NOW);
    const c = await conv(id);
    expect(c.lastMessage).toEqual({ preview: null, kind: "phone", senderId: "cust" });
    expect(c.unread.trav).toBe(1);
    await reportContentHandler(call("trav", { targetType: "conversation", targetId: id, reason: "scam" }));
    const digits = PHONES.cust.slice(4);
    for (const path of [`conversations/${id}/messages`, "audit_log", "reports", "conversations", "chat_state"]) {
      expect(await dump(path)).not.toContain(digits);
    }
  });

  it("stop sharing removes it; sharing again works", async () => {
    const id = await ask("cust", await publish());
    await agree(id);
    await sharePhoneHandler(call("cust", { requestId: id }), NOW);
    await stopSharingPhoneHandler(call("cust", { requestId: id }), NOW);
    expect((await db().doc(`conversations/${id}/shared_phones/cust`).get()).exists).toBe(false);
    expect((await conv(id)).phoneShared.cust).toBe(false);
    await sharePhoneHandler(call("cust", { requestId: id }), NOW);
    expect((await db().doc(`conversations/${id}/shared_phones/cust`).get()).get("phone")).toBe(PHONES.cust);
  });

  it("no phone on the account: phone-required", async () => {
    const id = await ask("cust", await publish());
    await agree(id);
    await adminAuth().updateUser("cust", { phoneNumber: null });
    await expectCode(sharePhoneHandler(call("cust", { requestId: id }), NOW), "failed-precondition", "phone-required");
  });
});

// -------------------------------------------------------------- photos

describe("chat photos (D4: re-encoded on the server)", () => {
  async function upload(uid: string, data: Buffer): Promise<void> {
    await bucket().file(`chat_uploads/${uid}/pending.jpg`).save(data, { contentType: "image/jpeg" });
  }

  it("a photo is re-encoded (no EXIF / GPS), stored by message id, the slot cleared", async () => {
    const id = await ask("cust", await publish());
    await upload("cust", await jpegWithGps());
    const now = new Date(); // the Storage emulator stamps uploads with real time
    const { messageId } = await sendMessageHandler(
      call("cust", { requestId: id, clientMessageId: randomUUID(), kind: "photo", text: "Like this one" }),
      now,
    );
    const [m] = await messages(id);
    expect(m.photoPath).toMatch(new RegExp(`^chat_photos/${id}/${messageId}_[0-9a-f]{12}\\.jpg$`));
    expect(m.text).toBe("Like this one");
    const [stored] = await bucket().file(m.photoPath).download();
    expect(await hasExif(stored)).toBe(false);
    expect((await bucket().file("chat_uploads/cust/pending.jpg").exists())[0]).toBe(false);
    expect((await conv(id)).lastMessage).toEqual({ preview: null, kind: "photo", senderId: "cust" });
  });

  it("refuses a file that is not a picture, and a missing upload", async () => {
    const id = await ask("cust", await publish());
    const data = { requestId: id, clientMessageId: randomUUID(), kind: "photo", text: null };
    await expectCode(sendMessageHandler(call("cust", data), new Date()), "failed-precondition", "photo-missing");
    await upload("cust", Buffer.from("<svg onload=alert(1)>"));
    await expectCode(sendMessageHandler(call("cust", data), new Date()), "invalid-argument", "invalid-photo");
    expect(await messages(id)).toHaveLength(0);
  });

  it("receipt photos: traveler only, after the fee is agreed", async () => {
    const id = await ask("cust", await publish());
    await upload("trav", await realJpeg());
    const receipt = (uid: string): Promise<{ messageId: string }> =>
      sendMessageHandler(call(uid, { requestId: id, clientMessageId: randomUUID(), kind: "receipt", text: null }), new Date());
    await expectCode(receipt("trav"), "failed-precondition", "receipt-not-allowed");
    // The photo saved for the refused message was removed again.
    expect((await bucket().getFiles({ prefix: `chat_photos/${id}/` }))[0]).toHaveLength(0);
    await agree(id);
    await upload("cust", await realJpeg());
    await expectCode(receipt("cust"), "failed-precondition", "receipt-not-allowed");
    await upload("trav", await realJpeg());
    await expect(receipt("trav")).resolves.toBeDefined();
  });

  it("a photo to a closed chat is refused and not kept", async () => {
    const id = await ask("cust", await publish());
    await cancelRequestHandler(call("cust", { requestId: id }), NOW);
    await upload("cust", await realJpeg());
    await expectCode(
      sendMessageHandler(call("cust", { requestId: id, clientMessageId: randomUUID(), kind: "photo", text: null }), new Date()),
      "failed-precondition",
      "chat-closed",
    );
    expect((await bucket().getFiles({ prefix: `chat_photos/${id}/` }))[0]).toHaveLength(0);
  });
});

describe("setProfilePhoto (D4, closes BLM-R-0008)", () => {
  it("re-encodes the uploaded picture as the profile photo, at most 512 px, no EXIF", async () => {
    await bucket().file("avatar_uploads/cust/pending.jpg").save(await jpegWithGps(1200, 900), { contentType: "image/jpeg" });
    await expect(setProfilePhotoHandler(call("cust", {}), new Date())).resolves.toEqual({ photoPath: "users/cust/avatar.jpg" });
    expect((await db().doc("users/cust").get()).get("photoPath")).toBe("users/cust/avatar.jpg");
    const [stored] = await bucket().file("users/cust/avatar.jpg").download();
    expect(await hasExif(stored)).toBe(false);
    const sharp = (await import("sharp")).default;
    const meta = await sharp(stored).metadata();
    expect(Math.max(meta.width ?? 0, meta.height ?? 0)).toBe(512);
  });

  it("refuses without an upload, without a profile, and when suspended", async () => {
    await expectCode(setProfilePhotoHandler(call("cust", {}), new Date()), "failed-precondition", "photo-missing");
    await expectCode(setProfilePhotoHandler(call("ghost", {}), new Date()), "failed-precondition", "profile-required");
    await db().doc("users/cust").update({ isSuspended: true });
    await expectCode(setProfilePhotoHandler(call("cust", {}), new Date()), "permission-denied", "account-suspended");
    await expectCode(setProfilePhotoHandler(call("cust2", { path: "x" }), new Date()), "invalid-argument");
  });
});

// --------------------------------------------------------------- block

describe("block (D3)", () => {
  it("closes every chat and request between the two; the blocked person sees only 'closed'", async () => {
    const tripId = await publish("trav", 3);
    const open = await ask("cust", tripId);
    const agreedTrip = await publish("trav", 3);
    const agreed = await ask("cust", agreedTrip);
    await agree(agreed);
    await sharePhoneHandler(call("cust", { requestId: agreed }), NOW);
    await sharePhoneHandler(call("trav", { requestId: agreed }), NOW);
    const other = await ask("cust2", tripId);
    const { blockId } = await blockUserHandler(call("trav", { requestId: open }), NOW);
    // Both shared numbers are gone and neither side can write.
    expect((await db().collection(`conversations/${agreed}/shared_phones`).get()).size).toBe(0);
    expect((await conv(agreed)).phoneShared).toEqual({ cust: false, trav: false });
    await expectCode(send("cust", agreed, "hello?"), "failed-precondition", "chat-closed");
    await expectCode(send("trav", agreed, "hello?"), "failed-precondition", "chat-closed");
    expect(blockId).toBe("trav_cust");
    for (const id of [open, agreed]) {
      const r = (await db().doc(`trip_requests/${id}`).get()).data()!;
      expect(r.status).toBe("cancelled");
      expect(r.closeReason).toBe("closed");
      expect(JSON.stringify(r)).not.toContain("block");
      expect((await conv(id)).state).toBe("read_only");
      expect((await conv(id)).closedReason).toBe("closed");
    }
    // The agreed place went back to the trip.
    expect((await db().doc(`trips/${agreedTrip}`).get()).get("acceptedRequests")).toBe(0);
    // Someone else's chat is not touched.
    expect((await conv(other)).state).toBe("open");
    // The real reason and the actor are in audit_log (admins only).
    const audit = await db().collection("audit_log").where("requestId", "==", agreed).where("to", "==", "cancelled").get();
    expect(audit.docs[0].get("reason")).toBe("blocked");
    expect(audit.docs[0].get("actorUid")).toBe("trav");
  });

  it("no new requests either way while blocked (answer looks like a closed trip)", async () => {
    const tripId = await publish("trav");
    const id = await ask("cust", tripId);
    await blockUserHandler(call("cust", { requestId: id }), NOW);
    await expectCode(ask("cust", tripId), "failed-precondition", "trip-closed");
    const custTrip = await publish("cust");
    await expectCode(ask("trav", custTrip), "failed-precondition", "trip-closed");
    // Another customer still can.
    await expect(ask("cust2", tripId)).resolves.toBeDefined();
  });

  it("unblock: only the blocker, by block id; nothing reopens", async () => {
    const tripId = await publish("trav");
    const id = await ask("cust", tripId);
    const { blockId } = await blockUserHandler(call("cust", { requestId: id }), NOW);
    await expectCode(unblockUserHandler(call("trav", { blockId }), NOW), "not-found", "block-not-found");
    await expectCode(unblockUserHandler(call("cust", { blockId: "../x" }), NOW), "invalid-argument", "invalid-blockId");
    await unblockUserHandler(call("cust", { blockId }), NOW);
    expect((await db().doc(`blocks/${blockId}`).get()).exists).toBe(false);
    expect((await conv(id)).state).toBe("read_only");
    await expect(ask("cust", tripId)).resolves.toBeDefined();
  });

  it("input is a request id only (never a raw user id)", async () => {
    await expectCode(blockUserHandler(call("cust", { uid: "trav" }), NOW), "invalid-argument");
  });
});

// -------------------------------------------------------------- report

describe("report a conversation", () => {
  it("a party reports; the last messages are copied as evidence; once per person", async () => {
    const id = await ask("cust", await publish());
    await send("trav", id, "Pay me first or no deal");
    await reportContentHandler(call("cust", { targetType: "conversation", targetId: id, reason: "scam", note: "Asked to pay first" }));
    const report = (await db().doc(`reports/cust_conversation_${id}`).get()).data()!;
    expect(report.reportedUid).toBe("trav");
    expect(report.evidence).toHaveLength(1);
    expect(report.evidence[0]).toMatchObject({ senderId: "trav", kind: "text", text: "Pay me first or no deal" });
    expect(report.evidence[0].id).toMatch(/^trav_/);
    expect(report.evidence[0].createdAt).toBeDefined();
    await expectCode(
      reportContentHandler(call("cust", { targetType: "conversation", targetId: id, reason: "scam" })),
      "already-exists",
    );
  });

  it("a stranger cannot report it (same answer as a missing one)", async () => {
    const id = await ask("cust", await publish());
    await expectCode(reportContentHandler(call("stranger", { targetType: "conversation", targetId: id, reason: "scam" })), "not-found");
    await expectCode(reportContentHandler(call("stranger", { targetType: "conversation", targetId: "nope", reason: "scam" })), "not-found");
  });
});

// ------------------------------------------------------ account deletion

describe("account deletion (chat)", () => {
  it("scrubs the user's messages, photos, preview, number, blocks and chat state", async () => {
    const id = await ask("cust", await publish());
    await agree(id);
    await send("trav", id, "Hello");
    await send("cust", id, "My secret text");
    await bucket().file("chat_uploads/cust/pending.jpg").save(await realJpeg(), { contentType: "image/jpeg" });
    const { messageId } = await sendMessageHandler(
      call("cust", { requestId: id, clientMessageId: randomUUID(), kind: "photo", text: "photo caption" }),
      new Date(),
    );
    await sharePhoneHandler(call("cust", { requestId: id }), NOW);
    await sharePhoneHandler(call("trav", { requestId: id }), NOW);
    await send("cust", id, "secret last words");
    expect((await conv(id)).lastMessage.preview).toBe("secret last words");
    await blockUserHandler(call("cust2", { requestId: await ask("cust2", await publish("cust")) }), NOW);
    await deleteMyAccountHandler(call("cust"));

    const all = await messages(id);
    for (const m of all.filter((x) => x.senderId === "cust")) {
      expect(m.deleted).toBe(true);
      expect(m.text).toBeNull();
      expect(m.photoPath).toBeNull();
    }
    expect(all.find((m) => m.senderId === "trav")?.text).toBe("Hello");
    expect(messageId).toMatch(/^cust_/);
    expect((await bucket().getFiles({ prefix: `chat_photos/${id}/` }))[0]).toHaveLength(0);
    const c = await conv(id);
    expect(c.state).toBe("read_only");
    expect(c.closedReason).toBe("closed");
    expect(c.lastMessage.preview).toBeNull();
    expect(JSON.stringify(c)).not.toContain("secret");
    expect((await db().doc(`conversations/${id}/shared_phones/cust`).get()).exists).toBe(false);
    expect((await db().collection("blocks").where("blockedUid", "==", "cust").get()).size).toBe(0);
    expect((await db().doc("chat_state/cust").get()).exists).toBe(false);
  });

  it("many messages are scrubbed (bounded paging)", async () => {
    const id = await ask("cust", await publish());
    const batch = db().batch();
    for (let i = 0; i < 300; i++) {
      batch.set(db().doc(`conversations/${id}/messages/cust_${i}`), { senderId: "cust", kind: "text", text: `m${i}`, deleted: false });
    }
    await batch.commit();
    await deleteMyAccountHandler(call("cust"));
    const left = await db().collection(`conversations/${id}/messages`).where("deleted", "==", false).get();
    expect(left.size).toBe(0);
  });
});

// --------------------------------------------- review round 1 additions

describe("limits (D2) and photo safety", () => {
  async function atLimit(uid: string, action: keyof typeof RATE_LIMITS): Promise<void> {
    await db()
      .doc(`rate_limits/${uid}`)
      .set({ [action]: { count: RATE_LIMITS[action].max, startedAt: Timestamp.fromDate(NOW) } }, { merge: true });
  }

  it("every chat limit key exists with the plan's numbers", () => {
    expect(RATE_LIMITS.sendMessage_min).toMatchObject({ max: 20, windowSeconds: 60 });
    expect(RATE_LIMITS.sendMessage_day.max).toBe(200);
    expect(RATE_LIMITS.sendPhoto_day.max).toBe(30);
    expect(RATE_LIMITS.blockUser.max).toBe(10);
    for (const key of ["markConversationRead", "sharePhone", "stopSharingPhone", "unblockUser", "setProfilePhoto"] as const) {
      expect(RATE_LIMITS[key].max).toBeGreaterThan(0);
    }
  });

  it("200 messages a day", async () => {
    const id = await ask("cust", await publish());
    await atLimit("cust", "sendMessage_day");
    await expectCode(send("cust", id, "one more"), "resource-exhausted");
  });

  it("30 photos a day (no photo work done)", async () => {
    const id = await ask("cust", await publish());
    await atLimit("cust", "sendPhoto_day");
    await bucket().file("chat_uploads/cust/pending.jpg").save(await realJpeg(), { contentType: "image/jpeg" });
    await expectCode(
      sendMessageHandler(call("cust", { requestId: id, clientMessageId: randomUUID(), kind: "photo", text: null }), NOW),
      "resource-exhausted",
    );
    expect((await bucket().file("chat_uploads/cust/pending.jpg").exists())[0]).toBe(true);
  });

  it("10 blocks a day and the share limit", async () => {
    const id = await ask("cust", await publish());
    await atLimit("cust", "blockUser");
    await expectCode(blockUserHandler(call("cust", { requestId: id }), NOW), "resource-exhausted");
    await agree(id);
    await atLimit("cust", "sharePhone");
    await expectCode(sharePhoneHandler(call("cust", { requestId: id }), NOW), "resource-exhausted");
  });

  it("a stranger's photo is refused before any photo work or Storage write", async () => {
    const id = await ask("cust", await publish());
    await bucket().file("chat_uploads/stranger/pending.jpg").save(await realJpeg(), { contentType: "image/jpeg" });
    await expectCode(
      sendMessageHandler(call("stranger", { requestId: id, clientMessageId: randomUUID(), kind: "photo", text: null }), new Date()),
      "not-found",
    );
    const [files] = await bucket().getFiles({ prefix: `chat_photos/${id}/` });
    expect(files).toHaveLength(0);
    // The upload was never touched.
    expect((await bucket().file("chat_uploads/stranger/pending.jpg").exists())[0]).toBe(true);
  });

  it("the same photo message sent twice at once is stored once", async () => {
    const id = await ask("cust", await publish());
    await bucket().file("chat_uploads/cust/pending.jpg").save(await realJpeg(), { contentType: "image/jpeg" });
    const data = { requestId: id, clientMessageId: randomUUID(), kind: "photo", text: "twice" };
    const now = new Date();
    const results = await Promise.allSettled([
      sendMessageHandler(call("cust", data), now),
      sendMessageHandler(call("cust", data), now),
    ]);
    expect(results.some((r) => r.status === "fulfilled")).toBe(true);
    const stored = await messages(id);
    expect(stored).toHaveLength(1);
    // Each send writes its own file; only the stored message's file stays,
    // so the picture the other person saw can never be swapped.
    const [files] = await bucket().getFiles({ prefix: `chat_photos/${id}/` });
    expect(files.map((f) => f.name)).toEqual([stored[0].photoPath]);
  });
});

describe("unread counters repair themselves", () => {
  it("markConversationRead clears a stuck badge and rebuilds the total", async () => {
    const id = await ask("cust", await publish());
    // The chat count says 0 but the badge still counts 2 (and the total is wrong).
    await db().doc("chat_state/trav").set({ unreadTotal: 99, unreadBy: { [id]: 2, other: 3 } });
    await markConversationReadHandler(call("trav", { requestId: id }), NOW);
    const state = (await db().doc("chat_state/trav").get()).data()!;
    expect(state.unreadTotal).toBe(3);
    expect(state.unreadBy).toEqual({ other: 3 });
  });
});

describe("report evidence", () => {
  it("keeps only the last 30 messages, and a phone message never holds a number", async () => {
    const id = await ask("cust", await publish());
    await agree(id);
    const batch = db().batch();
    for (let i = 0; i < 35; i++) {
      batch.set(db().doc(`conversations/${id}/messages/trav_m${String(i).padStart(2, "0")}`), {
        senderId: "trav",
        kind: "text",
        text: `m${i}`,
        photoPath: null,
        deleted: false,
        // Real time: sharePhone stamps its message with server time.
        createdAt: Timestamp.fromMillis(Date.now() - (100 - i) * 1000),
      });
    }
    await batch.commit();
    await sharePhoneHandler(call("trav", { requestId: id }), NOW);
    await reportContentHandler(call("cust", { targetType: "conversation", targetId: id, reason: "scam" }));
    const report = (await db().doc(`reports/cust_conversation_${id}`).get()).data()!;
    expect(report.evidence).toHaveLength(CHAT_LIMITS.reportEvidenceMax);
    const evidence = report.evidence as { kind: string; text: string | null }[];
    expect(evidence.some((e) => e.kind === "phone")).toBe(true);
    expect(JSON.stringify(report)).not.toContain(PHONES.trav);
    expect(evidence.some((e) => e.text === "m0")).toBe(false);
  });
});
