/**
 * Phase 8: two-way reviews (SPEC 17, decision D1, ADR 0011).
 *
 * One review per person per completed order: reviews/{orderId}_{role of the
 * writer}. It waits until both people wrote, or until 7 days after the
 * order completed; then it is published. Clients never write reviews.
 *
 * Averages: one person counts once in another person's average (their newest
 * published review), so two friends cannot push a number up with many
 * orders (BLM-R-0026). rating_votes holds that one score per pair,
 * traveler_stats the whole-number sums.
 */
import { randomBytes } from "node:crypto";

import { DocumentData, FieldPath, FieldValue, QueryDocumentSnapshot, Timestamp, Transaction } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";

import { readPerson, requireActive } from "./account_status";
import { adminLog, everybody, optionalNote, refuseOwn, requireAdmin } from "./admin_guard";
import { requireUid } from "./auth_guard";
import { REVIEW_LIMITS, REVIEW_MODERATION_REASONS, REVIEW_SCORES, ReviewScore } from "./config";
import { errorCode } from "./errors";
import { db } from "./firebase";
import { notify } from "./notify";
import { orderRef } from "./order_writes";
import { toDate } from "./public_trip";
import { enforceRateLimit } from "./rate_limit";
import { hasContactOrLink } from "./validation";

export type ReviewRole = "customer" | "traveler";
const OTHER: Record<ReviewRole, ReviewRole> = { customer: "traveler", traveler: "customer" };
const ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;
const DAY_MS = 24 * 3600_000;

const reviews = (): FirebaseFirestore.CollectionReference => db().collection("reviews");
export const reviewId = (orderId: string, byRole: ReviewRole): string => `${orderId}_${byRole}`;
const voteRef = (toUid: string, toRole: ReviewRole, fromUid: string): FirebaseFirestore.DocumentReference =>
  db().collection("rating_votes").doc(`${toUid}_${toRole}_${fromUid}`);
export const statsRef = (uid: string): FirebaseFirestore.DocumentReference => db().collection("traveler_stats").doc(uid);

const invalid = (field: string): HttpsError => new HttpsError("invalid-argument", `invalid-${field}`);
const refused = (message: string): HttpsError => new HttpsError("failed-precondition", message);

function record(data: unknown, keys: string[]): Record<string, unknown> {
  if (typeof data !== "object" || data === null || Array.isArray(data)) throw invalid("input");
  for (const key of Object.keys(data)) if (!keys.includes(key)) throw invalid(key);
  return data as Record<string, unknown>;
}

export interface ReviewInput {
  orderId: string;
  scores: Record<ReviewScore, number>;
  text: string | null;
}

export function parseReviewInput(raw: unknown): ReviewInput {
  const data = record(raw, ["orderId", "scores", "text"]);
  if (typeof data.orderId !== "string" || !ID_PATTERN.test(data.orderId)) throw invalid("orderId");
  const given = record(data.scores, [...REVIEW_SCORES]);
  const scores = {} as Record<ReviewScore, number>;
  for (const name of REVIEW_SCORES) {
    const n = given[name];
    if (typeof n !== "number" || !Number.isInteger(n) || n < 1 || n > 5) throw invalid(name);
    scores[name] = n;
  }
  let text: string | null = null;
  if (data.text !== undefined && data.text !== null) {
    if (typeof data.text !== "string") throw invalid("text");
    const clean = data.text.replace(/[ \t]+/g, " ").replace(/\n{3,}/g, "\n\n").trim();
    if (clean.length > REVIEW_LIMITS.textMax) throw invalid("text");
    if (hasContactOrLink(clean)) throw new HttpsError("invalid-argument", "contact-info");
    text = clean.length === 0 ? null : clean;
  }
  return { orderId: data.orderId, scores, text };
}

// --------------------------------------------------------------- averages

interface Vote {
  toUid: string;
  toRole: ReviewRole;
  fromUid: string;
  /** The review that counts now, or null when none is left. */
  winner: { id: string; score: number } | null;
}

interface PreparedVote extends Vote {
  profileExists: boolean;
  oldScore: number | null;
  stats: DocumentData | undefined;
}

/**
 * Reads what a changed vote needs. `change` is the review that is about to
 * be published (add) or hidden (remove): the query cannot see that yet.
 */
async function prepareVote(
  tx: Transaction,
  data: DocumentData,
  id: string,
  change: { add: boolean; publishedAt: Date },
): Promise<PreparedVote> {
  const toUid = String(data.toUid);
  const toRole = data.toRole as ReviewRole;
  const fromUid = String(data.fromUid);
  // References first: a broken id throws here, before any read has started
  // (a read left behind would fail later with nobody listening).
  const profileRef = db().collection("users").doc(toUid);
  const pairRef = voteRef(toUid, toRole, fromUid);
  const sumsRef = statsRef(toUid);
  const [newest, vote, stats, profile] = await Promise.all([
    tx.get(
      reviews()
        .where("toUid", "==", toUid)
        .where("toRole", "==", toRole)
        .where("fromUid", "==", fromUid)
        .where("state", "==", "published")
        .orderBy("publishedAt", "desc")
        .limit(2),
    ),
    tx.get(pairRef),
    tx.get(sumsRef),
    tx.get(profileRef),
  ]);
  const candidates = newest.docs
    .filter((d) => d.id !== id)
    .map((d) => ({ id: d.id, at: toDate(d.get("publishedAt"))?.getTime() ?? 0, score: overall(d.data()) }));
  if (change.add) candidates.push({ id, at: change.publishedAt.getTime(), score: overall(data) });
  candidates.sort((a, b) => b.at - a.at);
  const best = candidates[0];
  return {
    toUid,
    toRole,
    fromUid,
    winner: best ? { id: best.id, score: best.score } : null,
    profileExists: profile.exists,
    oldScore: vote.exists ? Number(vote.get("score")) : null,
    stats: stats.data(),
  };
}

const overall = (data: DocumentData): number => Number((data.scores as Record<string, unknown>).overall);

/** Writes the vote, the sums and the public average. Writes only. */
function writeVote(tx: Transaction, v: PreparedVote): void {
  if (!v.profileExists) return;
  const ref = voteRef(v.toUid, v.toRole, v.fromUid);
  if (v.winner) {
    tx.set(ref, {
      toUid: v.toUid,
      toRole: v.toRole,
      fromUid: v.fromUid,
      score: v.winner.score,
      reviewId: v.winner.id,
      updatedAt: FieldValue.serverTimestamp(),
    });
  } else if (v.oldScore !== null) {
    tx.delete(ref);
  }
  const old = (v.stats?.[v.toRole] ?? {}) as Record<string, unknown>;
  const sum = Number(old.sum ?? 0) - (v.oldScore ?? 0) + (v.winner?.score ?? 0);
  const count = Number(old.count ?? 0) - (v.oldScore === null ? 0 : 1) + (v.winner ? 1 : 0);
  tx.set(statsRef(v.toUid), { [v.toRole]: { sum, count }, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  const average = count > 0 ? Math.round((sum / count) * 100) / 100 : 0;
  tx.update(db().collection("users").doc(v.toUid), {
    ...(v.toRole === "traveler"
      ? { ratingAvg: average, ratingCount: count }
      : { customerRatingAvg: average, customerRatingCount: count }),
    updatedAt: FieldValue.serverTimestamp(),
  });
}

function publishNotification(tx: Transaction, id: string, data: DocumentData): void {
  notify(tx, {
    id: `review_${id}`,
    uid: String(data.toUid),
    type: "new_review",
    params: { requestId: String(data.orderId) },
  });
}

// ----------------------------------------------------------- submitReview

/** submitReview: see the file comment. The other person learns nothing. */
export async function submitReviewHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ state: "waiting" | "published" }> {
  const uid = requireUid(request);
  const input = parseReviewInput(request.data);
  await enforceRateLimit(uid, "submitReview", now);

  return db().runTransaction(async (tx) => {
    const [person, orderSnap] = await Promise.all([
      readPerson(tx, uid),
      tx.get(orderRef(input.orderId)),
    ]);
    const profile = requireActive(person);
    const order = orderSnap.data();
    const role: ReviewRole | null = order?.customerId === uid ? "customer" : order?.travelerId === uid ? "traveler" : null;
    if (!order || !role) throw new HttpsError("not-found", "order-not-found");
    if (order.status !== "completed") throw refused("not-completed");
    const closedAt = toDate(order.closedAt);
    const revealAt = new Date((closedAt ?? now).getTime() + REVIEW_LIMITS.openDays * DAY_MS);
    if (now.getTime() >= revealAt.getTime()) throw refused("review-closed");
    const toUid = String(role === "customer" ? order.travelerId : order.customerId);
    const mineId = reviewId(input.orderId, role);
    const otherReviewId = reviewId(input.orderId, OTHER[role]);
    const [mine, theirs, other] = await Promise.all([
      tx.get(reviews().doc(mineId)),
      tx.get(reviews().doc(otherReviewId)),
      tx.get(db().collection("users").doc(toUid)),
    ]);
    if (mine.exists) throw new HttpsError("already-exists", "already-reviewed");
    if (!other.exists) throw refused("other-unavailable");

    const publishNow = theirs.exists;
    const data: DocumentData = {
      orderId: input.orderId,
      fromUid: uid,
      toUid,
      byRole: role,
      toRole: OTHER[role],
      fromSummary: {
        displayName: (profile.displayName as string | undefined) ?? "",
        photoPath: (profile.photoPath as string | null | undefined) ?? null,
      },
      scores: input.scores,
      text: input.text,
      state: publishNow ? "published" : "waiting",
      revealAt: Timestamp.fromDate(revealAt),
      createdAt: FieldValue.serverTimestamp(),
      publishedAt: publishNow ? Timestamp.fromDate(now) : null,
    };
    const votes: PreparedVote[] = [];
    if (publishNow) {
      votes.push(await prepareVote(tx, data, mineId, { add: true, publishedAt: now }));
      if (theirs.get("state") === "waiting") {
        votes.push(await prepareVote(tx, theirs.data()!, theirs.id, { add: true, publishedAt: now }));
      }
    }
    tx.create(reviews().doc(mineId), data);
    if (publishNow) {
      publishNotification(tx, mineId, data);
      if (theirs.get("state") === "waiting") {
        tx.update(theirs.ref, { state: "published", publishedAt: Timestamp.fromDate(now) });
        publishNotification(tx, theirs.id, theirs.data()!);
      }
      for (const v of votes) writeVote(tx, v);
    }
    return { state: publishNow ? ("published" as const) : ("waiting" as const) };
  });
}

// -------------------------------------------------------------------- job

/** Publishes reviews whose 7 days are over. One broken one is skipped. */
export async function runReviewPublishing(
  now: Date = new Date(),
  pageSize = 200,
): Promise<{ published: number; failed: number }> {
  const result = { published: 0, failed: 0 };
  let last: QueryDocumentSnapshot | null = null;
  for (let pass = 0; pass < 100; pass++) {
    let query = reviews()
      .where("state", "==", "waiting")
      .where("revealAt", "<=", Timestamp.fromDate(now))
      .orderBy("revealAt")
      .limit(pageSize);
    if (last) query = query.startAfter(last);
    const page = await query.get();
    for (const doc of page.docs) {
      try {
        const done = await db().runTransaction(async (tx) => {
          const fresh = await tx.get(doc.ref);
          const data = fresh.data();
          if (!data || data.state !== "waiting") return false;
          // The writer's account is gone (its deletion may still be running).
          const writer = await tx.get(db().collection("users").doc(String(data.fromUid)));
          if (!writer.exists) {
            tx.delete(doc.ref);
            return false;
          }
          const vote = await prepareVote(tx, data, doc.id, { add: true, publishedAt: now });
          if (!vote.profileExists) {
            tx.delete(doc.ref); // about a person who deleted their account
            return false;
          }
          tx.update(doc.ref, { state: "published", publishedAt: Timestamp.fromDate(now) });
          publishNotification(tx, doc.id, data);
          writeVote(tx, vote);
          return true;
        });
        if (done) result.published++;
      } catch (error) {
        result.failed++;
        logger.error("review publishing failed", { reviewId: doc.id, code: errorCode(error) });
      }
    }
    if (page.size < pageSize) break;
    last = page.docs[page.docs.length - 1];
  }
  return result;
}

// -------------------------------------------------------------- moderation

/**
 * moderateReview: an admin (custom claim) hides a published review or shows
 * it again. The average is worked out again.
 */
export async function moderateReviewHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ state: "published" | "hidden" }> {
  const uid = await requireAdmin(request);
  const data = record(request.data, ["reviewId", "hide", "reason", "note"]);
  if (typeof data.reviewId !== "string" || !ID_PATTERN.test(data.reviewId)) throw invalid("reviewId");
  if (typeof data.hide !== "boolean") throw invalid("hide");
  const hide = data.hide;
  const reason = data.reason;
  if (typeof reason !== "string" || !(REVIEW_MODERATION_REASONS as readonly string[]).includes(reason)) throw invalid("reason");
  const note = optionalNote(data.note);
  const ref = reviews().doc(data.reviewId);
  await enforceRateLimit(uid, "moderateReview", now);

  return db().runTransaction(async (tx) => {
    const review = (await tx.get(ref)).data();
    if (!review || review.state === "waiting") throw new HttpsError("not-found", "review-not-found");
    await refuseOwn(tx, uid, [review.fromUid, review.toUid]);
    const to = hide ? ("hidden" as const) : ("published" as const);
    if (review.state === to) return { state: to };
    const vote = await prepareVote(tx, review, ref.id, {
      add: !hide,
      publishedAt: toDate(review.publishedAt) ?? now,
    });
    tx.update(ref, { state: to });
    writeVote(tx, vote);
    adminLog(tx, {
      adminUid: uid,
      action: hide ? "hide_review" : "show_review",
      target: `reviews/${ref.id}`,
      targetUid: String(review.fromUid),
      targetUids: everybody([review.fromUid, review.toUid]),
      before: review.state as string,
      after: to,
      reason,
      note,
    });
    return { state: to };
  });
}

/** What a report about a review keeps (discovery.ts). */
export async function reviewForReport(uid: string, id: string): Promise<DocumentData> {
  const review = (await reviews().doc(id).get()).data();
  // Waiting, hidden and missing look the same: nobody learns that a review
  // is waiting.
  if (!review || review.state !== "published") throw new HttpsError("not-found", "target-not-found");
  if (review.fromUid === uid) throw new HttpsError("invalid-argument", "invalid-targetId");
  return {
    reportedUid: review.fromUid as string,
    evidence: [{ text: review.text as string | null, scores: review.scores as DocumentData }],
  };
}

// ------------------------------------------------- profile -> reviews sync

/** Keeps the writer's name and photo fresh on published reviews. */
export async function syncReviewSummaries(
  uid: string,
  before: DocumentData | undefined,
  after: DocumentData | undefined,
  pageSize = 200,
): Promise<number> {
  if (!before || !after) return 0;
  if (before.displayName === after.displayName && before.photoPath === after.photoPath) return 0;
  let updated = 0;
  for await (const doc of pages(reviews().where("fromUid", "==", uid), pageSize)) {
    await db().runTransaction(async (tx) => {
      const [review, profile] = await Promise.all([tx.get(doc.ref), tx.get(db().collection("users").doc(uid))]);
      if (!profile.exists || review.get("fromUid") !== uid) return;
      tx.update(doc.ref, {
        fromSummary: {
          displayName: (profile.get("displayName") as string | undefined) ?? "",
          photoPath: (profile.get("photoPath") as string | null | undefined) ?? null,
        },
      });
    });
    updated++;
  }
  return updated;
}

async function* pages(base: FirebaseFirestore.Query, pageSize: number): AsyncGenerator<QueryDocumentSnapshot> {
  let last: QueryDocumentSnapshot | null = null;
  for (;;) {
    let query = base.orderBy(FieldPath.documentId()).limit(pageSize);
    if (last) query = query.startAfter(last);
    const page = await query.get();
    yield* page.docs;
    if (page.size < pageSize) return;
    last = page.docs[page.docs.length - 1];
  }
}

// ------------------------------------------------------- account deletion

/**
 * Runs after the profile is gone (so no new review can be written).
 * - Reviews about the person, their votes and sums: deleted.
 * - Waiting reviews they wrote: deleted.
 * - Published reviews they wrote: stars stay; text, name, photo and id go.
 *   The review and the vote get the same random id (one per pair, linked to
 *   nothing), so the average does not jump and an admin can still hide it.
 */
export async function deleteReviewData(uid: string, pageSize = 200): Promise<void> {
  const firestore = db();
  for await (const doc of pages(reviews().where("toUid", "==", uid), pageSize)) await doc.ref.delete();
  for await (const doc of pages(firestore.collection("rating_votes").where("toUid", "==", uid), pageSize)) {
    await doc.ref.delete();
  }
  await statsRef(uid).delete();

  const aliases = new Map<string, string>();
  const alias = (toUid: unknown, toRole: unknown): string => {
    const key = `${String(toUid)}_${String(toRole)}`;
    const known = aliases.get(key) ?? `gone_${randomBytes(12).toString("hex")}`;
    aliases.set(key, known);
    return known;
  };
  // Votes first: a run that failed half way finds the pair's id on them.
  for await (const doc of pages(firestore.collection("rating_votes").where("fromUid", "==", uid), pageSize)) {
    const data = doc.data();
    const kept: unknown = data.goneAs;
    const id = typeof kept === "string" ? kept : alias(data.toUid, data.toRole);
    aliases.set(`${String(data.toUid)}_${String(data.toRole)}`, id);
    if (kept === undefined) await doc.ref.update({ goneAs: id });
  }
  for await (const doc of pages(reviews().where("fromUid", "==", uid), pageSize)) {
    // Read again: the job may have published it a moment ago.
    await firestore.runTransaction(async (tx) => {
      const review = (await tx.get(doc.ref)).data();
      if (review?.fromUid !== uid) return;
      if (review.state === "waiting") {
        tx.delete(doc.ref);
        return;
      }
      tx.update(doc.ref, {
        fromUid: alias(review.toUid, review.toRole),
        fromSummary: { displayName: null, photoPath: null, deleted: true },
        text: null,
      });
    });
  }
  for await (const doc of pages(firestore.collection("rating_votes").where("fromUid", "==", uid), pageSize)) {
    await firestore.runTransaction(async (tx) => {
      const vote = (await tx.get(doc.ref)).data();
      if (!vote) return;
      const { goneAs, ...rest } = vote;
      // Missing when the vote was made after the first loop.
      const id = typeof goneAs === "string" ? goneAs : alias(vote.toUid, vote.toRole);
      tx.set(voteRef(String(vote.toUid), vote.toRole as ReviewRole, id), { ...rest, fromUid: id });
      tx.delete(doc.ref);
    });
  }
}
