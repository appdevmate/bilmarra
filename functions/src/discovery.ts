/**
 * Phase 3 callables: favorites (SPEC 22-A, 22-B) and trip reports.
 *
 * Clients can never write `favorites` or `reports` directly (firestore.rules):
 * these functions apply the rate limit, the favorites cap and the
 * one-report-per-trip rule, which security rules cannot enforce.
 */
import { FieldValue } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { isAvailable, readPerson, requireActive } from "./account_status";
import { requireUid } from "./auth_guard";
import {
  FAVORITES_MAX,
  FAVORITE_TYPES,
  FavoriteType,
  REPORT_NOTE_MAX,
  REPORT_REASONS,
  ReportReason,
  VISIBLE_TRIP_STATUSES,
} from "./config";
import { conversationEvidence } from "./conversations";
import { db } from "./firebase";
import { prefsFrom } from "./push";
import { enforceRateLimit } from "./rate_limit";
import { reviewForReport } from "./reviews";
import { keyedHash } from "./secrets";

function invalid(field: string): HttpsError {
  return new HttpsError("invalid-argument", `invalid-${field}`);
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function onlyKeys(data: Record<string, unknown>, allowed: string[]): void {
  for (const key of Object.keys(data)) {
    if (!allowed.includes(key)) throw invalid(key);
  }
}

/** Firestore document ids used here: letters, digits, _ and -. */
const ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;

export interface SetFavoriteInput {
  type: FavoriteType;
  targetId: string;
  saved: boolean;
}

export function parseSetFavoriteInput(data: unknown): SetFavoriteInput {
  if (!isRecord(data)) throw invalid("input");
  onlyKeys(data, ["type", "targetId", "saved"]);
  const { type, targetId, saved } = data;
  if (typeof type !== "string" || !(FAVORITE_TYPES as readonly string[]).includes(type)) {
    throw invalid("type");
  }
  if (typeof targetId !== "string" || !ID_PATTERN.test(targetId)) throw invalid("targetId");
  if (typeof saved !== "boolean") throw invalid("saved");
  return { type: type as FavoriteType, targetId, saved };
}

export function favoriteId(uid: string, type: FavoriteType, targetId: string): string {
  return `${uid}_${type}_${targetId}`;
}

/**
 * setFavorite: follow / unfollow a traveler, save / unsave a destination.
 * Idempotent. A server-only counter in favorite_counts/{uid} keeps the
 * total at or below FAVORITES_MAX.
 */
export async function setFavoriteHandler(
  request: CallableRequest<unknown>,
): Promise<{ saved: boolean }> {
  const uid = requireUid(request);
  const input = parseSetFavoriteInput(request.data);
  await enforceRateLimit(uid, "setFavorite");
  requireActive(await readPerson(null, uid));
  if (input.type === "traveler" && input.targetId === uid) {
    throw invalid("targetId");
  }

  const firestore = db();
  const favoriteRef = firestore
    .collection("favorites")
    .doc(favoriteId(uid, input.type, input.targetId));
  const counterRef = firestore.collection("favorite_counts").doc(uid);

  await firestore.runTransaction(async (tx) => {
    const [favorite, counter, profile, settings] = await Promise.all([
      tx.get(favoriteRef),
      tx.get(counterRef),
      readPerson(tx, uid),
      tx.get(firestore.collection("user_private").doc(uid)),
    ]);
    // Read again inside the transaction: an account deleted (or suspended)
    // meanwhile makes this transaction retry and then fail, so no favorite
    // is left behind for a user who no longer exists.
    requireActive(profile);
    // Never below 0 (account deletion of a followed traveler decrements).
    const count = Math.max(0, Number(counter.get("count") ?? 0));
    if (input.saved) {
      if (favorite.exists) return;
      // A suspended traveler looks the same as a missing one.
      const found =
        input.type === "traveler"
          ? isAvailable(await readPerson(tx, input.targetId))
          : (await tx.get(firestore.collection("places").doc(input.targetId))).exists;
      if (!found) throw new HttpsError("not-found", "target-not-found");
      if (count >= FAVORITES_MAX) {
        throw new HttpsError("resource-exhausted", "favorites-limit");
      }
      tx.set(favoriteRef, {
        uid,
        type: input.type,
        targetId: input.targetId,
        // Phase 8: a copy of the trip alert switch (reminders.ts).
        ...(input.type === "destination"
          ? { alerts: prefsFrom(settings.get("notificationPrefs")).tripAlerts }
          : {}),
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      tx.set(counterRef, { count: count + 1 }, { merge: true });
    } else {
      if (!favorite.exists) return;
      tx.delete(favoriteRef);
      tx.set(counterRef, { count: Math.max(0, count - 1) }, { merge: true });
    }
  });
  return { saved: input.saved };
}

export interface ReportInput {
  targetType: "trip" | "conversation" | "review" | "user";
  targetId: string;
  reason: ReportReason;
  note: string | null;
}

export function parseReportInput(data: unknown): ReportInput {
  if (!isRecord(data)) throw invalid("input");
  onlyKeys(data, ["targetType", "targetId", "reason", "note"]);
  const { targetType, targetId, reason, note } = data;
  if (targetType !== "trip" && targetType !== "conversation" && targetType !== "review" && targetType !== "user") throw invalid("targetType");
  if (typeof targetId !== "string" || !ID_PATTERN.test(targetId)) throw invalid("targetId");
  if (typeof reason !== "string" || !(REPORT_REASONS as readonly string[]).includes(reason)) {
    throw invalid("reason");
  }
  let cleanNote: string | null = null;
  if (note !== undefined && note !== null) {
    if (typeof note !== "string") throw invalid("note");
    const trimmed = note.trim();
    if (trimmed.length > REPORT_NOTE_MAX) throw invalid("note");
    cleanNote = trimmed.length === 0 ? null : trimmed;
  }
  return { targetType, targetId, reason: reason as ReportReason, note: cleanNote };
}

/**
 * reportContent: one report per user per trip, conversation, review
 * or person, for the dashboard. The reporter is taken from the sign-in, never from
 * input. A conversation report (Phase 6) needs the caller to be one of its
 * two people and copies the last messages as evidence (never a phone
 * number: numbers are not stored in messages).
 */
export async function reportContentHandler(
  request: CallableRequest<unknown>,
): Promise<{ reported: true }> {
  const uid = requireUid(request);
  const input = parseReportInput(request.data);
  await enforceRateLimit(uid, "reportContent");
  requireActive(await readPerson(null, uid));

  const firestore = db();
  let extra: Record<string, unknown>;
  if (input.targetType === "conversation") {
    const request = await firestore.collection("trip_requests").doc(input.targetId).get();
    const customerId: unknown = request.get("customerId");
    const travelerId: unknown = request.get("travelerId");
    if (!request.exists || (customerId !== uid && travelerId !== uid)) {
      throw new HttpsError("not-found", "target-not-found");
    }
    extra = {
      reportedUid: customerId === uid ? travelerId : customerId,
      evidence: await conversationEvidence(input.targetId),
    };
  } else if (input.targetType === "review") {
    // Phase 8: a copy of the text and stars stays, also after the writer
    // deletes their account.
    extra = await reviewForReport(uid, input.targetId);
  } else if (input.targetType === "user") {
    // Phase 9: a profile. A suspended person looks like a missing one.
    if (input.targetId === uid) throw invalid("targetId");
    const person = await readPerson(null, input.targetId);
    if (!isAvailable(person)) throw new HttpsError("not-found", "target-not-found");
    extra = {
      reportedUid: input.targetId,
      evidence: [
        {
          text: [person.data?.displayName, person.data?.bio].filter((t) => typeof t === "string").join("\n"),
          photoPath: (person.data?.photoPath as string | null | undefined) ?? null,
        },
      ],
    };
  } else {
    extra = await tripForReport(uid, input.targetId);
  }
  const reportRef = firestore.collection("reports").doc(reportId(uid, input.targetType, input.targetId));
  try {
    await reportRef.create({
      reporterId: uid,
      targetType: input.targetType,
      targetId: input.targetId,
      reason: input.reason,
      note: input.note,
      status: "open",
      ...extra,
      createdAt: FieldValue.serverTimestamp(),
    });
  } catch (error) {
    // Firestore ALREADY_EXISTS (gRPC code 6): this user already reported it.
    if ((error as { code?: unknown }).code === 6) {
      throw new HttpsError("already-exists", "already-reported");
    }
    throw error;
  }
  return { reported: true };
}

/**
 * One report per person per target. A keyed hash (Phase 10, BLM-T-0102): the
 * id is shown on the dashboard and must not tell who reported.
 */
export const reportId = (uid: string, targetType: string, targetId: string): string =>
  keyedHash("id", `report:${uid}:${targetType}:${targetId}`).slice(0, 40);

/** What a trip report keeps (since Phase 9): the traveler and the notes. */
async function tripForReport(uid: string, tripId: string): Promise<Record<string, unknown>> {
  const trip = await db().collection("trips").doc(tripId).get();
  const status: unknown = trip.get("status");
  if (
    !trip.exists ||
    typeof status !== "string" ||
    !(VISIBLE_TRIP_STATUSES as readonly string[]).includes(status)
  ) {
    throw new HttpsError("not-found", "target-not-found");
  }
  if (trip.get("travelerId") === uid) throw invalid("targetId");
  return {
    reportedUid: trip.get("travelerId") as string,
    evidence: [{ text: (trip.get("notes") as string | null | undefined) ?? null }],
  };
}
