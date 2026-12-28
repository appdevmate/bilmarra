/**
 * Push notifications (Phase 8, SPEC 18, ADR 0012).
 *
 * TEST SENDER: the Emulator Suite has no Cloud Messaging. On the emulator
 * EmulatorPushSender writes the exact message to `push_log` and sends
 * nothing. FcmPushSender (the real one) is NOT tested against Firebase yet
 * (risk BLM-R-0027).
 *
 * Phones are kept in push_devices/{sha256 of the Firebase Installation ID}.
 * Registration tokens are deprecated; new apps send to the installation id.
 * The id is never logged or returned.
 */
import { createHash } from "node:crypto";

import { DocumentData, FieldValue, Timestamp } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";

import { requireUid } from "./auth_guard";
import { PUSH_LIMITS, isEmulator } from "./config";
import { blockRef, conversationRef } from "./conversations";
import { db } from "./firebase";
import { Language, PUSH_TEXTS, PushType } from "./notification_texts";
import { NOTIFICATION_GROUPS, NOTIFICATION_TYPES, NotificationGroup, NotificationParams, NotificationType } from "./notify";
import { toDate } from "./public_trip";
import { enforceRateLimit } from "./rate_limit";

// ---------------------------------------------------------------- senders

export interface PushMessage {
  uid: string;
  type: PushType;
  language: Language;
  title: string;
  body: string;
  /** App route that a tap opens. The app checks it again. */
  route: string;
  /** A newer push with the same tag replaces the older one on the phone. */
  tag: string;
}

export interface PushSender {
  /** Sends to these installation ids; returns the ones that are gone. */
  send(message: PushMessage, installationIds: string[]): Promise<string[]>;
}

/** What Firebase gets for one phone. Exported for tests. */
export function fcmPayload(m: PushMessage, fid: string): Parameters<ReturnType<typeof getMessaging>["send"]>[0] {
  return {
    fid,
    notification: { title: m.title, body: m.body },
    data: { type: m.type, route: m.route },
    android: { priority: "high", notification: { tag: m.tag, channelId: "bilmarra_updates" } },
    apns: { headers: { "apns-collapse-id": m.tag.slice(0, 64) }, payload: { aps: { sound: "default" } } },
  };
}

const GONE = new Set([
  "messaging/installation-id-not-registered",
  "messaging/registration-token-not-registered",
]);

/** The real sender. Not tested against Firebase yet (BLM-R-0027). */
export class FcmPushSender implements PushSender {
  async send(message: PushMessage, installationIds: string[]): Promise<string[]> {
    if (installationIds.length === 0) return [];
    db(); // makes sure the Admin app exists
    const answer = await getMessaging().sendEach(installationIds.map((fid) => fcmPayload(message, fid)));
    const gone: string[] = [];
    answer.responses.forEach((r, i) => {
      if (r.success) return;
      const code = r.error?.code ?? "unknown";
      if (GONE.has(code)) gone.push(installationIds[i]);
      else logger.warn("push failed", { type: message.type, code });
    });
    return gone;
  }
}

/** MOCK for the emulator: writes the message down, sends nothing. */
export class EmulatorPushSender implements PushSender {
  async send(message: PushMessage, installationIds: string[]): Promise<string[]> {
    await db().collection("push_log").add({
      label: "TEST ONLY: written by the emulator, not sent to a phone",
      ...message,
      phones: installationIds.length,
      at: FieldValue.serverTimestamp(),
    });
    return [];
  }
}

export const defaultSender = (): PushSender => (isEmulator() ? new EmulatorPushSender() : new FcmPushSender());

// ---------------------------------------------------------------- phones

const INSTALLATION_ID = /^[A-Za-z0-9_-]{16,128}$/;
const deviceId = (fid: string): string => createHash("sha256").update(fid).digest("hex");
const deviceRef = (fid: string): FirebaseFirestore.DocumentReference => db().collection("push_devices").doc(deviceId(fid));

function parseDevice(data: unknown, keys: string[]): { fid: string; platform: string } {
  if (typeof data !== "object" || data === null || Array.isArray(data)) {
    throw new HttpsError("invalid-argument", "invalid-input");
  }
  const d = data as Record<string, unknown>;
  for (const key of Object.keys(d)) if (!keys.includes(key)) throw new HttpsError("invalid-argument", `invalid-${key}`);
  if (typeof d.installationId !== "string" || !INSTALLATION_ID.test(d.installationId)) {
    throw new HttpsError("invalid-argument", "invalid-installationId");
  }
  const platform = d.platform;
  if (!keys.includes("platform")) return { fid: d.installationId, platform: "" };
  if (platform !== "android" && platform !== "ios") throw new HttpsError("invalid-argument", "invalid-platform");
  return { fid: d.installationId, platform };
}

/** registerDevice: this phone gets the caller's pushes (and nobody else's). */
export async function registerDeviceHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ registered: true }> {
  const uid = requireUid(request);
  const { fid, platform } = parseDevice(request.data, ["installationId", "platform"]);
  await enforceRateLimit(uid, "registerDevice", now);
  const devices = db().collection("push_devices");
  await db().runTransaction(async (tx) => {
    const [profile, old, mine] = await Promise.all([
      tx.get(db().collection("users").doc(uid)),
      tx.get(deviceRef(fid)),
      tx.get(devices.where("uid", "==", uid)),
    ]);
    if (!profile.exists) throw new HttpsError("failed-precondition", "profile-required");
    if (profile.get("isSuspended") === true) throw new HttpsError("permission-denied", "account-suspended");
    // One phone, one account: a new account takes the phone over. The audit
    // entry never holds the installation id.
    const before: unknown = old.get("uid");
    if (old.exists && before !== uid) {
      tx.create(db().collection("audit_log").doc(), {
        type: "push_device",
        action: "moved",
        actorUid: uid,
        previousUid: before,
        at: FieldValue.serverTimestamp(),
      });
    }
    const others = mine.docs
      .filter((d) => d.id !== old.id)
      .sort((a, b) => (toDate(a.get("seenAt"))?.getTime() ?? 0) - (toDate(b.get("seenAt"))?.getTime() ?? 0));
    for (const doc of others.slice(0, Math.max(0, others.length - PUSH_LIMITS.maxPhones + 1))) tx.delete(doc.ref);
    tx.set(old.ref, { uid, installationId: fid, platform, seenAt: Timestamp.fromDate(now) });
  });
  return { registered: true };
}

/** unregisterDevice: only the account that owns the phone can remove it. */
export async function unregisterDeviceHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ registered: false }> {
  const uid = requireUid(request);
  const { fid } = parseDevice(request.data, ["installationId"]);
  await enforceRateLimit(uid, "registerDevice", now);
  await db().runTransaction(async (tx) => {
    const doc = await tx.get(deviceRef(fid));
    if (doc.exists && doc.get("uid") === uid) tx.delete(doc.ref);
  });
  return { registered: false };
}

// --------------------------------------------------------------- switches

export type NotificationPrefs = Record<NotificationGroup, boolean>;

/** Everything on at the start, except trip alerts (D3). */
export const DEFAULT_PREFS: NotificationPrefs = { orders: true, messages: true, reviews: true, tripAlerts: false };

export function prefsFrom(stored: unknown): NotificationPrefs {
  const s = (typeof stored === "object" && stored !== null ? stored : {}) as Record<string, unknown>;
  const out = { ...DEFAULT_PREFS };
  for (const g of NOTIFICATION_GROUPS) if (typeof s[g] === "boolean") out[g] = s[g];
  return out;
}

/** 22:00 to 08:00 in Qatar (UTC+3, no summer time). */
export function isNightInQatar(now: Date): boolean {
  const hour = (now.getUTCHours() + 3) % 24;
  return hour >= 22 || hour < 8;
}

// --------------------------------------------------------------- delivery

/** The app route of a notification. */
export function routeFor(type: PushType, params: NotificationParams): string {
  if (type === "new_message" && params.requestId) return `/orders/requests/${params.requestId}/chat`;
  if ((type === "leave_review" || type === "new_review") && params.requestId) return `/orders/requests/${params.requestId}/review`;
  if (type === "friend_joined") return "/profile/invite";
  if (params.requestId) return `/orders/requests/${params.requestId}`;
  if (params.tripId) return `/trips/${params.tripId}`;
  return "/notifications";
}

/**
 * True once per key: a trigger that runs twice sends once. Hashed, because a
 * key can hold a user id and the claim outlives a deleted account.
 */
async function claim(key: string, now: Date): Promise<boolean> {
  try {
    await db().collection("push_claims").doc(createHash("sha256").update(key).digest("hex")).create({ at: Timestamp.fromDate(now) });
    return true;
  } catch (error) {
    if ((error as { code?: unknown }).code === 6) return false;
    throw error;
  }
}

/** Checks the person, the switch and the phones again, then sends. */
async function deliver(
  uid: string,
  type: PushType,
  group: NotificationGroup,
  params: NotificationParams,
  tag: string,
  sender: PushSender,
  now: Date,
): Promise<boolean> {
  const [profile, settings, devices] = await Promise.all([
    db().collection("users").doc(uid).get(),
    db().collection("user_private").doc(uid).get(),
    db().collection("push_devices").where("uid", "==", uid).get(),
  ]);
  if (!profile.exists || profile.get("isSuspended") === true) return false;
  if (!prefsFrom(settings.get("notificationPrefs"))[group]) return false;
  if (group === "tripAlerts" && isNightInQatar(now)) return false;
  // No phone: nothing to send. The emulator still writes the message down.
  if (devices.empty && !isEmulator()) return false;
  const language: Language = settings.get("preferredLanguage") === "ar" ? "ar" : "en";
  const ids = devices.docs.map((d) => String(d.get("installationId")));
  const gone = await sender.send(
    { uid, type, language, ...PUSH_TEXTS[type][language], route: routeFor(type, params), tag },
    ids,
  );
  for (const fid of gone) {
    // Only if the phone still belongs to this account.
    await db().runTransaction(async (tx) => {
      const doc = await tx.get(deviceRef(fid));
      if (doc.get("uid") === uid) tx.delete(doc.ref);
    });
  }
  return true;
}

const tooOld = (createdAt: unknown, now: Date): boolean => {
  const at = toDate(createdAt);
  return at !== null && now.getTime() - at.getTime() > PUSH_LIMITS.maxAgeMinutes * 60_000;
};

/** Trigger on notifications/{id}: sends its push. */
export async function pushNotification(
  id: string,
  sender: PushSender = defaultSender(),
  now: Date = new Date(),
): Promise<boolean> {
  const snap = await db().collection("notifications").doc(id).get();
  const data = snap.data();
  if (!data) return false;
  const uid = String(data.uid);
  // A person whose account was deleted keeps no list.
  if (!(await db().collection("users").doc(uid).get()).exists) {
    await snap.ref.delete();
    return false;
  }
  if (tooOld(data.createdAt, now) || !(await claim(`n_${id}`, now))) return false;
  const type = data.type as NotificationType;
  const params = (data.params ?? {}) as NotificationParams;
  // One order, one line on the phone: the newest state replaces the older.
  const tag = params.requestId ? `order_${params.requestId}` : id;
  return deliver(uid, type, NOTIFICATION_TYPES[type], params, tag, sender, now);
}

/**
 * Trigger on conversations/{id}/messages/{id}: push only, no list entry (the
 * chat badge shows it). Never writes chat_state (BLM-R-0023).
 */
export async function pushChatMessage(
  requestId: string,
  messageId: string,
  message: DocumentData | undefined,
  sender: PushSender = defaultSender(),
  now: Date = new Date(),
): Promise<boolean> {
  if (!message || message.deleted === true || tooOld(message.createdAt, now)) return false;
  const senderId = String(message.senderId);
  const conv = (await conversationRef(requestId).get()).data();
  const people = Array.isArray(conv?.participantIds) ? (conv.participantIds as unknown[]).map(String) : [];
  const uid = people.find((p) => p !== senderId);
  if (!conv || !uid || conv.state !== "open") return false;
  const [a, b] = await Promise.all([blockRef(uid, senderId).get(), blockRef(senderId, uid).get()]);
  if (a.exists || b.exists) return false;
  if (!(await claim(`m_${requestId}_${messageId}`, now))) return false;
  return deliver(uid, "new_message", "messages", { requestId }, `chat_${requestId}`, sender, now);
}

/** Account deletion: phones first, so nothing is sent any more. */
export async function deleteDevices(uid: string): Promise<void> {
  const snap = await db().collection("push_devices").where("uid", "==", uid).get();
  await Promise.all(snap.docs.map((d) => d.ref.delete()));
}

/** Account deletion, last step: the list itself. */
export async function deleteNotifications(uid: string, pageSize = 300): Promise<void> {
  for (let pass = 0; pass < 200; pass++) {
    const snap = await db().collection("notifications").where("uid", "==", uid).limit(pageSize).get();
    if (snap.empty) return;
    const batch = db().batch();
    snap.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
    if (snap.size < pageSize) return;
  }
}
