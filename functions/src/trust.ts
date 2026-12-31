/**
 * Phase 8: the "Trusted traveler" badge (SPEC 6 Level 3, decision D2, ADR
 * 0011). Only this file writes users.isTrustedTraveler.
 *
 * Kept apart from verificationLevel on purpose: a "3" would suggest that
 * the identity check (Level 2, Phase 9) was done.
 */
import { DocumentData, FieldPath, FieldValue, QueryDocumentSnapshot, Transaction } from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";

import { Person, isAvailable, isSuspendedStatus, statusRef } from "./account_status";
import { TRUST_RULES } from "./config";
import { errorCode } from "./errors";
import { db } from "./firebase";
import { toDate } from "./public_trip";

const DAY_MS = 24 * 3600_000;

/** Counted when an order completes. Writing it twice changes nothing. */
export function recordTrustPair(tx: Transaction, travelerId: string, customerId: string): void {
  tx.set(db().collection("trust_pairs").doc(`${travelerId}_${customerId}`), {
    travelerId,
    customerId,
    lastAt: FieldValue.serverTimestamp(),
  });
}

export interface TrustFacts {
  suspended: boolean;
  level: number;
  accountAgeDays: number;
  /** Different customers who are verified, active and still exist. */
  customers: number;
  /** Different customers who are suspended now. */
  suspendedCustomers: number;
  /** Scores of verified, active people who still exist. */
  scores: number[];
  publicAverage: number;
  publicCount: number;
  openProblem: boolean;
}

/** The rule itself (D2). Pure. */
export function isTrusted(had: boolean, f: TrustFacts): boolean {
  const R = TRUST_RULES;
  if (f.suspended || f.level < 1) return false;
  if (had) {
    if (f.publicCount > 0 && f.publicAverage < R.loseBelow) return false;
    // A customer who deleted their account does not take the badge away;
    // customers who turned out to be bad accounts do.
    return !(f.suspendedCustomers > 0 && f.customers < R.customers);
  }
  const average = f.scores.length > 0 ? f.scores.reduce((a, b) => a + b, 0) / f.scores.length : 0;
  return (
    f.accountAgeDays >= R.accountDays &&
    f.customers >= R.customers &&
    f.scores.length >= R.raters &&
    average >= R.average &&
    !f.openProblem
  );
}

async function peopleOf(ids: string[]): Promise<Person[]> {
  if (ids.length === 0) return [];
  const [profiles, statuses] = await Promise.all([
    db().getAll(...ids.map((id) => db().collection("users").doc(id))),
    db().getAll(...ids.map(statusRef)),
  ]);
  return ids.map((uid, i) => ({ uid, data: profiles[i].data(), suspended: isSuspendedStatus(statuses[i]) }));
}

const counts = (p: Person): boolean => isAvailable(p) && Number(p.data?.verificationLevel ?? 0) >= 1;

async function factsFor(uid: string, profile: DocumentData, now: Date): Promise<Omit<TrustFacts, "suspended">> {
  const firestore = db();
  const [pairs, votes, problems] = await Promise.all([
    firestore.collection("trust_pairs").where("travelerId", "==", uid).limit(300).get(),
    firestore.collection("rating_votes").where("toUid", "==", uid).where("toRole", "==", "traveler").limit(300).get(),
    firestore.collection("orders").where("travelerId", "==", uid).where("status", "==", "disputed").get(),
  ]);
  const [customers, raters] = await Promise.all([
    peopleOf(pairs.docs.map((d) => String(d.get("customerId")))),
    peopleOf(votes.docs.map((d) => String(d.get("fromUid")))),
  ]);
  const created = toDate(profile.createdAt);
  return {
    level: Number(profile.verificationLevel ?? 0),
    accountAgeDays: created ? (now.getTime() - created.getTime()) / DAY_MS : 0,
    customers: customers.filter(counts).length,
    suspendedCustomers: customers.filter((p) => p.suspended).length,
    scores: votes.docs.filter((_, i) => counts(raters[i])).map((d) => Number(d.get("score"))),
    publicAverage: Number(profile.ratingAvg ?? 0),
    publicCount: Number(profile.ratingCount ?? 0),
    // Holds made by the system are nobody's complaint.
    openProblem: problems.docs.some((d) => {
      const by: unknown = (d.get("dispute") as DocumentData | null)?.byRole;
      return by === "customer" || by === "traveler";
    }),
  };
}

/** Works the badge out again. Returns the new value, or null for no change. */
export async function evaluateTrust(uid: string, now: Date = new Date()): Promise<boolean | null> {
  const ref = db().collection("users").doc(uid);
  const profile = (await ref.get()).data();
  if (!profile || profile.isSample === true) return null;
  const had = profile.isTrustedTraveler === true;
  // Most people: nothing to work out.
  if (!had && Number(profile.completedOrders ?? 0) < TRUST_RULES.customers) return null;
  const facts = await factsFor(uid, profile, now);
  return db().runTransaction(async (tx) => {
    const [snap, status] = await Promise.all([tx.get(ref), tx.get(statusRef(uid))]);
    const fresh = snap.data();
    if (!fresh) return null;
    const before = fresh.isTrustedTraveler === true;
    const next = isTrusted(before, {
      ...facts,
      suspended: isSuspendedStatus(status),
      level: Number(fresh.verificationLevel ?? 0),
      publicAverage: Number(fresh.ratingAvg ?? 0),
      publicCount: Number(fresh.ratingCount ?? 0),
    });
    if (next === before) return null;
    tx.update(ref, { isTrustedTraveler: next, updatedAt: FieldValue.serverTimestamp() });
    tx.create(db().collection("audit_log").doc(), {
      type: "trust",
      uid,
      from: before,
      to: next,
      actor: "system",
      at: FieldValue.serverTimestamp(),
    });
    return next;
  });
}

const TRUST_FIELDS = ["ratingAvg", "ratingCount", "completedOrders", "verificationLevel"];

/** From onUserProfileWritten: only when something that counts changed. */
export async function trustOnProfileChange(
  uid: string,
  before: DocumentData | undefined,
  after: DocumentData | undefined,
  now: Date = new Date(),
): Promise<void> {
  if (!before || !after || !TRUST_FIELDS.some((f) => before[f] !== after[f])) return;
  await evaluateTrust(uid, now);
}

/**
 * Daily: account age, closed problems and suspended customers change without
 * a write on the traveler. Pages over everyone who has a rating.
 */
export async function runDailyTrust(now: Date = new Date(), pageSize = 200): Promise<{ changed: number; failed: number }> {
  const result = { changed: 0, failed: 0 };
  let last: QueryDocumentSnapshot | null = null;
  for (;;) {
    let query = db().collection("traveler_stats").orderBy(FieldPath.documentId()).limit(pageSize);
    if (last) query = query.startAfter(last);
    const page = await query.get();
    for (let i = 0; i < page.docs.length; i += 20) {
      const answers = await Promise.allSettled(page.docs.slice(i, i + 20).map((d) => evaluateTrust(d.id, now)));
      for (const a of answers) {
        if (a.status === "rejected") {
          result.failed++;
          logger.error("trust check failed", { code: errorCode(a.reason) });
        } else if (a.value !== null) result.changed++;
      }
    }
    if (page.size < pageSize) break;
    last = page.docs[page.docs.length - 1];
  }
  logger.info("daily trust run", result);
  return result;
}

/** Account deletion: both directions. */
export async function deleteTrustData(uid: string): Promise<void> {
  for (const field of ["travelerId", "customerId"] as const) {
    for (let pass = 0; pass < 100; pass++) {
      const snap = await db().collection("trust_pairs").where(field, "==", uid).limit(300).get();
      if (snap.empty) break;
      const batch = db().batch();
      snap.docs.forEach((d) => batch.delete(d.ref));
      await batch.commit();
    }
  }
}
