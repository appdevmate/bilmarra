/**
 * Safety signals (SPEC 21, Phase 10, owner decision D2, BLM-D-0021): who an
 * admin should look at. Nothing happens to the person by itself.
 *
 * - Once a day the job starts from what happened in the last 30 days (never
 *   from all users) and writes safety_signals/{uid}, server only.
 * - Only different people with a confirmed phone count, each once, so fake
 *   accounts are less useful.
 * - "Looked at" hides a person until events after that pass the limit again.
 * - Refused texts and wrong codes are numbers per day in safety_counts/{uid},
 *   without the text.
 */
import { DocumentData, FieldValue, Query, QueryDocumentSnapshot, Timestamp, Transaction } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";

import { isSuspendedStatus, statusRef } from "./account_status";
import { adminInput, adminLog, refuseOwn, requireAdmin, requireId, requireNote } from "./admin_guard";
import { SIGNAL_RULES, SignalKind } from "./config";
import { errorCode } from "./errors";
import { adminAuth, db } from "./firebase";
import { enforceRateLimit } from "./rate_limit";

const DAY_MS = 24 * 3600_000;
const QATAR_MS = 3 * 3600_000;

export const signalRef = (uid: string): FirebaseFirestore.DocumentReference => db().collection("safety_signals").doc(uid);
export const countsRef = (uid: string): FirebaseFirestore.DocumentReference => db().collection("safety_counts").doc(uid);

/** The day in Qatar, as "2027-01-10". */
export const dayKey = (ms: number): string => new Date(ms + QATAR_MS).toISOString().slice(0, 10);

// ---------------------------------------------------------------- counters

type Counter = "refusedTexts" | "wrongCodes";

/** Never stops or changes the action it belongs to. */
export async function countSafety(uid: string, counter: Counter, now: Date = new Date()): Promise<void> {
  const day = dayKey(now.getTime());
  try {
    await db().runTransaction(async (tx) => {
      const doc = await tx.get(countsRef(uid));
      const today = Number((doc.get(counter) as Record<string, unknown> | undefined)?.[day] ?? 0);
      if (today >= SIGNAL_RULES.maxCountPerDay) return;
      tx.set(countsRef(uid), { [counter]: { [day]: today + 1 }, updatedAt: Timestamp.fromDate(now) }, { merge: true });
    });
  } catch (error) {
    logger.warn("safety count failed", { counter, code: errorCode(error) });
  }
}

const REFUSED: readonly string[] = ["contact-info", "item-not-allowed", "text-not-allowed"];

/** Wraps a callable with free text: a refused text is counted, then refused as before. */
export function countingRefusals<T>(
  handler: (request: CallableRequest<unknown>) => Promise<T>,
): (request: CallableRequest<unknown>) => Promise<T> {
  return async (request) => {
    try {
      return await handler(request);
    } catch (error) {
      const uid = request.auth?.uid;
      if (uid && error instanceof HttpsError && REFUSED.includes(error.message)) await countSafety(uid, "refusedTexts");
      throw error;
    }
  };
}

// --------------------------------------------------------------------- job

export interface Signal {
  kind: SignalKind;
  count: number;
  /** For "more than half": all orders of the person in the same time. */
  of: number | null;
}

interface Happened {
  /** The other person; null for the person's own act. */
  by: string | null;
  at: number;
}

/** What happened to or by one person. */
class Person {
  readonly reports: Happened[] = [];
  readonly blocks: Happened[] = [];
  readonly problems: Happened[] = [];
  readonly cancelled: Happened[] = [];
  readonly completed: Happened[] = [];
  /** Every ended order, for "more than half". */
  readonly ended: number[] = [];
  counts: DocumentData = {};

  signals(since: number, now: Date, confirmed: (uid: string) => boolean): Signal[] {
    const out: Signal[] = [];
    const R = SIGNAL_RULES;
    const others = (events: Happened[]): number =>
      new Set(events.filter((e) => e.at > since && e.by !== null && confirmed(e.by)).map((e) => e.by)).size;
    const add = (kind: SignalKind, count: number, of: number | null = null): void => {
      if (count >= R.limits[kind] && (of === null || count * 2 > of)) out.push({ kind, count, of });
    };
    add("reported", others(this.reports));
    add("blocked", others(this.blocks));
    add("problems", others(this.problems));
    add("cancelled", this.cancelled.filter((e) => e.at > since).length, this.ended.filter((at) => at > since).length);

    const pairs = new Map<string, number>();
    const completed = this.completed.filter((e) => e.at > since && e.by !== null);
    for (const e of completed) pairs.set(e.by!, (pairs.get(e.by!) ?? 0) + 1);
    add("same_person", Math.max(0, ...pairs.values()), completed.length);

    for (const [kind, field] of [["refused_texts", "refusedTexts"], ["wrong_codes", "wrongCodes"]] as const) {
      add(kind, this.dayTotal(field, since, now));
    }
    return out;
  }

  /** Whole days only: the day of "Looked at" itself is not counted again. */
  private dayTotal(field: Counter, since: number, now: Date): number {
    const first = dayKey(now.getTime() - (SIGNAL_RULES.countDays - 1) * DAY_MS);
    const looked = since > 0 ? dayKey(since) : "";
    return Object.entries((this.counts[field] ?? {}) as Record<string, unknown>)
      .filter(([day]) => day >= first && day > looked)
      .reduce((sum, [, n]) => sum + (Number(n) || 0), 0);
  }
}

async function readAll(query: Query, use: (doc: QueryDocumentSnapshot) => void, pageSize = 500): Promise<void> {
  let last: QueryDocumentSnapshot | null = null;
  for (;;) {
    const page: FirebaseFirestore.QuerySnapshot = await (last ? query.startAfter(last) : query).limit(pageSize).get();
    page.docs.forEach(use);
    if (page.size < pageSize) return;
    last = page.docs[page.docs.length - 1];
  }
}

const millis = (v: unknown): number => (v instanceof Timestamp ? v.toMillis() : 0);
const id = (v: unknown): string | null => (typeof v === "string" && v.length > 0 ? v : null);

/** Everything of the last 30 days, sorted by person. */
async function collect(now: Date): Promise<Map<string, Person>> {
  const people = new Map<string, Person>();
  const person = (uid: string): Person => {
    const p = people.get(uid) ?? new Person();
    people.set(uid, p);
    return p;
  };
  const from = Timestamp.fromMillis(now.getTime() - SIGNAL_RULES.days * DAY_MS);
  const recent = (name: string, field: string, ...fields: string[]): Query =>
    db().collection(name).where(field, ">=", from).orderBy(field).select(field, ...fields);

  await readAll(recent("reports", "createdAt", "reportedUid", "reporterId"), (d) => {
    const about = id(d.get("reportedUid"));
    const by = id(d.get("reporterId"));
    // Reports by the word list have no reporter: they are on the reports page.
    if (about && by) person(about).reports.push({ by, at: millis(d.get("createdAt")) });
  });
  await readAll(recent("blocks", "createdAt", "uid", "blockedUid"), (d) => {
    const about = id(d.get("blockedUid"));
    if (about) person(about).blocks.push({ by: id(d.get("uid")), at: millis(d.get("createdAt")) });
  });
  await readAll(recent("disputes", "createdAt", "openedBy", "customerId", "travelerId"), (d) => {
    const by = id(d.get("openedBy"));
    const about = id(by === d.get("customerId") ? d.get("travelerId") : d.get("customerId"));
    if (by && about) person(about).problems.push({ by, at: millis(d.get("createdAt")) });
  });
  await readAll(recent("orders", "closedAt", "status", "closeReason", "customerId", "travelerId"), (d) => {
    const at = millis(d.get("closedAt"));
    const [customer, traveler] = [id(d.get("customerId")), id(d.get("travelerId"))];
    if (!customer || !traveler) return;
    for (const [me, other, role] of [[customer, traveler, "customer"], [traveler, customer, "traveler"]] as const) {
      person(me).ended.push(at);
      if (d.get("status") === "completed") person(me).completed.push({ by: other, at });
      if (d.get("status") === "cancelled" && d.get("closeReason") === `by_${role}`) person(me).cancelled.push({ by: null, at });
    }
  });
  const week = Timestamp.fromMillis(now.getTime() - SIGNAL_RULES.countDays * DAY_MS);
  await readAll(db().collection("safety_counts").where("updatedAt", ">=", week).orderBy("updatedAt"), (d) => {
    person(d.id).counts = d.data();
  });
  return people;
}

async function withConfirmedPhone(uids: string[]): Promise<Set<string>> {
  const found = new Set<string>();
  for (let i = 0; i < uids.length; i += 100) {
    const answer = await adminAuth().getUsers(uids.slice(i, i + 100).map((uid) => ({ uid })));
    for (const user of answer.users) if (user.phoneNumber) found.add(user.uid);
  }
  return found;
}

export interface SignalResult {
  open: number;
  removed: number;
  failed: number;
}

/** Daily. Running it twice gives the same list. */
export async function runSafetySignals(now: Date = new Date()): Promise<SignalResult> {
  const result: SignalResult = { open: 0, removed: 0, failed: 0 };
  const people = await collect(now);
  // First with everybody and without "Looked at": most people stop here.
  const maybe = [...people].filter(([, p]) => p.signals(0, now, () => true).length > 0);
  const others = new Set(maybe.flatMap(([, p]) => [...p.reports, ...p.blocks, ...p.problems].map((e) => e.by)).filter((u) => u !== null));
  const confirmed = await withConfirmedPhone([...others]);

  const open = new Set<string>();
  for (const [uid, p] of maybe) {
    try {
      const written = await db().runTransaction(async (tx) => {
        const [profile, status, old] = await tx.getAll(db().collection("users").doc(uid), statusRef(uid), signalRef(uid));
        if (!profile.exists || isSuspendedStatus(status)) return false;
        const signals = p.signals(millis(old.get("lookedAt")), now, (u) => confirmed.has(u));
        if (signals.length === 0) return false;
        const wasOpen = old.get("status") === "open";
        tx.set(signalRef(uid), {
          uid,
          status: "open",
          signals,
          openedAt: wasOpen ? (old.get("openedAt") as Timestamp) : Timestamp.fromDate(now),
          updatedAt: Timestamp.fromDate(now),
          lookedAt: (old.get("lookedAt") as Timestamp | undefined) ?? null,
        });
        return true;
      });
      if (written) open.add(uid);
    } catch (error) {
      result.failed++;
      logger.error("safety signal failed", { code: errorCode(error) });
      open.add(uid); // keep what was there
    }
  }
  result.open = open.size;

  // Signals that ended, and "Looked at" marks that cover nothing any more.
  const old = Timestamp.fromMillis(now.getTime() - SIGNAL_RULES.days * DAY_MS);
  const gone: FirebaseFirestore.DocumentReference[] = [];
  const back: FirebaseFirestore.DocumentReference[] = [];
  await readAll(db().collection("safety_signals"), (d) => {
    const lookedAt = millis(d.get("lookedAt"));
    if (open.has(d.id)) return;
    if (lookedAt < old.toMillis()) gone.push(d.ref);
    else if (d.get("status") === "open") back.push(d.ref);
  });
  const writer = db().bulkWriter();
  // An account deleted meanwhile has no document any more (code 5): fine.
  const failed = (error: unknown): void => {
    if (errorCode(error) === "5") return;
    result.failed++;
    logger.error("safety signal failed", { code: errorCode(error) });
  };
  for (const ref of gone) writer.delete(ref).catch(failed);
  for (const ref of back) writer.update(ref, { status: "looked", signals: [] }).catch(failed);
  // Days that are too old to count.
  const first = dayKey(now.getTime() - (SIGNAL_RULES.countDays - 1) * DAY_MS);
  for (const [uid, p] of people) {
    const update: DocumentData = {};
    for (const field of ["refusedTexts", "wrongCodes"]) {
      for (const day of Object.keys((p.counts[field] ?? {}) as DocumentData)) {
        if (day < first) update[`${field}.${day}`] = FieldValue.delete();
      }
    }
    if (Object.keys(update).length > 0) writer.update(countsRef(uid), update).catch(failed);
  }
  await writer.close();
  result.removed = gone.length + back.length;
  logger.info("safety signals", { ...result });
  if (result.failed > 0) throw new Error(`safety signals: ${result.failed} failed`);
  return result;
}

// ------------------------------------------------------------------- admin

/** Closes an open signal in the transaction of the caller. Writes only. */
export function markLooked(tx: Transaction, signal: FirebaseFirestore.DocumentSnapshot): void {
  if (signal.get("status") !== "open") return;
  tx.update(signal.ref, { status: "looked", lookedAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp() });
}

/** lookedAtSignal {uid, note}: the admin looked; the note is in the log. */
export async function lookedAtSignalHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ status: "looked" }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["uid", "note"]);
  const uid = requireId(data.uid, "uid");
  const note = requireNote(data.note);
  await enforceRateLimit(adminUid, "adminWrite", now);
  await db().runTransaction(async (tx) => {
    await refuseOwn(tx, adminUid, [uid]);
    const signal = await tx.get(signalRef(uid));
    if (!signal.exists) throw new HttpsError("not-found", "signal-not-found");
    if (signal.get("status") !== "open") return;
    markLooked(tx, signal);
    adminLog(tx, {
      adminUid,
      action: "looked_at_signal",
      target: `users/${uid}`,
      targetUid: uid,
      before: "open",
      after: "looked",
      note,
    });
  });
  return { status: "looked" };
}

/** Account deletion. */
export async function deleteSignals(uid: string): Promise<void> {
  await Promise.all([signalRef(uid).delete(), countsRef(uid).delete()]);
}
