/**
 * How long data is kept (Phase 10, owner decision D1, BLM-D-0021, ADR 0016).
 * The table for people is docs/data-retention.md; a test compares it with
 * the collections and folders that exist.
 *
 * - Works in pages and stops when its time is over. The next run continues,
 *   because everything it finished no longer matches the queries.
 * - Files and subcollections go first, the document last: a run that stops
 *   half way finds the document again.
 * - Never touched: a request or trip that an open report names, a request
 *   with an open problem, and everything that has not ended.
 * - It changes no status and no `updatedAt` (lists sort by it), and sends
 *   nothing.
 * - `dryRun` only counts.
 */
import { DocumentData, FieldValue, Query, QueryDocumentSnapshot, Timestamp } from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";

import { chatStateRef, conversationRef } from "./conversations";
import { RETENTION } from "./config";
import { errorCode } from "./errors";
import { bucket, db } from "./firebase";
import { orderRef } from "./order_writes";
import { isVisibleStatus } from "./public_trip";
import { requestPhotoPath } from "./requests";

const DAY_MS = 24 * 3600_000;
const REVIEW_ROLES = ["customer", "traveler"] as const;

export interface StepResult {
  done: number;
  /** Kept because of an open report or problem. */
  held: number;
  failed: number;
}

export interface RetentionOptions {
  dryRun?: boolean;
  pageSize?: number;
  /** The scheduled function may run 9 minutes. */
  maxMillis?: number;
}

type Outcome = "done" | "held";
interface Step {
  name: string;
  query: Query;
  /** Says "held", or does the work (unless it is a dry run). */
  work: (doc: QueryDocumentSnapshot, dryRun: boolean) => Promise<Outcome>;
}

/** An open report names one of these ids. */
async function openReportOn(ids: string[]): Promise<boolean> {
  const found = await db().collection("reports").where("targetId", "in", ids).where("status", "==", "open").limit(1).get();
  return !found.empty;
}

async function requestIsHeld(requestId: string): Promise<boolean> {
  const [reported, problems] = await Promise.all([
    openReportOn([requestId, ...REVIEW_ROLES.map((role) => `${requestId}_${role}`)]),
    db().collection("disputes").where("orderId", "==", requestId).where("status", "==", "open").limit(1).get(),
  ]);
  return reported || !problems.empty;
}

const deleteFolder = async (prefix: string): Promise<void> => {
  await bucket().deleteFiles({ prefix });
};

/** Old unread marks would stay on the tab forever once the chat is empty. */
async function clearUnread(requestId: string, participants: unknown): Promise<void> {
  const people = Array.isArray(participants) ? participants.filter((p): p is string => typeof p === "string") : [];
  for (const uid of people) {
    await db().runTransaction(async (tx) => {
      const state = await tx.get(chatStateRef(uid));
      const unreadBy = (state.get("unreadBy") ?? {}) as Record<string, unknown>;
      if (!(requestId in unreadBy)) return;
      const rest = Object.entries(unreadBy)
        .filter(([id]) => id !== requestId)
        .reduce((sum, [, n]) => sum + Math.max(0, Number(n) || 0), 0);
      tx.set(chatStateRef(uid), { unreadTotal: rest, unreadBy: { [requestId]: FieldValue.delete() } }, { merge: true });
    });
  }
}

/** 6 months: the messages, the photos and the private texts of a request. */
async function removeDetails(doc: QueryDocumentSnapshot): Promise<void> {
  const id = doc.id;
  await deleteFolder(`chat_photos/${id}/`);
  await bucket().file(requestPhotoPath(id)).delete({ ignoreNotFound: true });

  const conversation = await conversationRef(id).get();
  if (conversation.exists) {
    await db().recursiveDelete(conversationRef(id).collection("messages"));
    await db().recursiveDelete(conversationRef(id).collection("shared_phones"));
    await clearUnread(id, conversation.get("participantIds"));
    await conversationRef(id).update({ lastMessage: null, unread: {}, messagesRemoved: true });
  }

  const offers = await doc.ref.collection("offers").get();
  const batch = db().batch();
  for (const offer of offers.docs) if ((offer.get("note") ?? null) !== null) batch.update(offer.ref, { note: null });
  await batch.commit();

  // Last: from now on this request is not found by the 6-month step.
  await doc.ref.update({
    "item.description": null,
    "item.brand": null,
    "item.url": null,
    "item.imagePath": null,
    instructions: null,
    detailsKept: false,
  });
}

/** 24 months: the order, the chat and the request. */
async function removeRequest(doc: QueryDocumentSnapshot): Promise<void> {
  if (doc.get("detailsKept") !== false) await removeDetails(doc);
  await deleteFolder(`evidence/orders/${doc.id}/`);
  await db().recursiveDelete(orderRef(doc.id));
  await db().recursiveDelete(conversationRef(doc.id));
  await db().recursiveDelete(doc.ref);
}

/**
 * A trip goes after its requests, so its trigger finds nothing to close. A
 * dry run removes no request: there, those that would be gone do not count.
 */
async function tripIsHeld(doc: QueryDocumentSnapshot, dryRun: boolean, limit: Timestamp): Promise<boolean> {
  if (isVisibleStatus(doc.get("status"))) return true;
  const requests = await db().collection("trip_requests").where("tripId", "==", doc.id).get();
  for (const request of requests.docs) {
    const ended = request.get("endedAt") as Timestamp | null | undefined;
    if (!dryRun || !ended || ended.toMillis() > limit.toMillis() || (await requestIsHeld(request.id))) return true;
  }
  return openReportOn([doc.id]);
}

/** Calendar months: what ended on 1 January is due on 1 July. */
export function monthsBefore(now: Date, months: number): Date {
  const day = new Date(now);
  day.setUTCDate(1);
  day.setUTCMonth(day.getUTCMonth() - months);
  const lastDay = new Date(Date.UTC(day.getUTCFullYear(), day.getUTCMonth() + 1, 0)).getUTCDate();
  day.setUTCDate(Math.min(now.getUTCDate(), lastDay));
  return day;
}
const monthsAgo = (now: Date, months: number): Timestamp => Timestamp.fromDate(monthsBefore(now, months));

/** The whole table of decision D1, in the order in which it runs. */
export function retentionSteps(now: Date): Step[] {
  const c = (name: string): FirebaseFirestore.CollectionReference => db().collection(name);
  const past = (name: string, field: string, limit: Timestamp): Query => c(name).where(field, "<=", limit).orderBy(field);
  const old = (name: string, field: string, months: number): Query => past(name, field, monthsAgo(now, months));
  const unused = Timestamp.fromMillis(now.getTime() - RETENTION.counterDays * DAY_MS);
  const guarded =
    (held: (doc: QueryDocumentSnapshot, dryRun: boolean) => Promise<boolean>, remove: (doc: QueryDocumentSnapshot) => Promise<void>): Step["work"] =>
    async (doc, dryRun) => {
      if (await held(doc, dryRun)) return "held";
      if (!dryRun) await remove(doc);
      return "done";
    };
  const free = (): Promise<boolean> => Promise.resolve(false);
  const deleteDoc = guarded(free, async (doc) => void (await doc.ref.delete()));
  const clearNote = guarded(free, async (doc) => void (await doc.ref.update({ note: null, hasNote: false })));
  const decided = (folder: "reports" | "disputes"): Step["work"] =>
    guarded(
      (doc) => Promise.resolve(doc.get("status") === "open"),
      async (doc) => {
        await deleteFolder(`evidence/${folder}/${doc.id}/`);
        await db().recursiveDelete(doc.ref);
      },
    );
  const D = RETENTION;
  return [
    {
      name: "request_details",
      query: c("trip_requests").where("detailsKept", "==", true).where("endedAt", "<=", monthsAgo(now, D.detailsMonths)).orderBy("endedAt"),
      work: guarded((doc) => requestIsHeld(doc.id), removeDetails),
    },
    {
      name: "requests",
      query: old("trip_requests", "endedAt", D.historyMonths),
      work: guarded((doc) => requestIsHeld(doc.id), removeRequest),
    },
    {
      name: "trips",
      query: old("trips", "expectedReturnAt", D.historyMonths),
      work: guarded((doc, dryRun) => tripIsHeld(doc, dryRun, monthsAgo(now, D.historyMonths)), async (doc) => void (await doc.ref.delete())),
    },
    { name: "reports", query: old("reports", "decidedAt", D.decidedMonths), work: decided("reports") },
    { name: "problems", query: old("disputes", "resolvedAt", D.decidedMonths), work: decided("disputes") },
    {
      name: "support",
      query: old("support_requests", "closedAt", D.decidedMonths),
      work: guarded(
        (doc) => Promise.resolve(doc.get("status") !== "closed"),
        (doc) => db().recursiveDelete(doc.ref),
      ),
    },
    { name: "sanctions", query: old("sanctions", "accountDeletedAt", D.decidedMonths), work: deleteDoc },
    ...(["admin_audit_logs", "sanctions"] as const).map((name) => ({
      name: `${name}_notes`,
      query: c(name).where("hasNote", "==", true).where("at", "<=", monthsAgo(now, D.noteMonths)).orderBy("at"),
      work: clearNote,
    })),
    { name: "admin_log", query: old("admin_audit_logs", "at", D.historyMonths), work: deleteDoc },
    { name: "status_log", query: old("audit_log", "at", D.historyMonths), work: deleteDoc },
    { name: "referrals", query: old("referrals", "createdAt", D.historyMonths), work: deleteDoc },
    { name: "account_deletions", query: old("account_deletions", "deletedAt", D.historyMonths), work: deleteDoc },
    { name: "rate_limits", query: past("rate_limits", "updatedAt", unused), work: deleteDoc },
    { name: "safety_counts", query: past("safety_counts", "updatedAt", unused), work: deleteDoc },
    { name: "alert_counts", query: past("alert_counts", "updatedAt", unused), work: deleteDoc },
  ];
}

const AT_ONCE = 10;

async function runStep(step: Step, dryRun: boolean, pageSize: number, outOfTime: () => boolean): Promise<StepResult> {
  const result: StepResult = { done: 0, held: 0, failed: 0 };
  let last: QueryDocumentSnapshot | null = null;
  while (!outOfTime()) {
    const page: FirebaseFirestore.QuerySnapshot<DocumentData> = await (last ? step.query.startAfter(last) : step.query)
      .limit(pageSize)
      .get();
    for (let i = 0; i < page.docs.length && !outOfTime(); i += AT_ONCE) {
      await Promise.all(
        page.docs.slice(i, i + AT_ONCE).map(async (doc) => {
          try {
            result[await step.work(doc, dryRun)]++;
          } catch (error) {
            // One broken document must not stop the others.
            result.failed++;
            logger.error("retention failed", { step: step.name, id: doc.id, code: errorCode(error) });
          }
        }),
      );
    }
    if (page.size < pageSize) break;
    last = page.docs[page.docs.length - 1];
  }
  return result;
}

/** dailyRetention. Throws at the end when something failed, so it shows. */
export async function runRetention(now: Date = new Date(), options: RetentionOptions = {}): Promise<Record<string, StepResult>> {
  const { dryRun = false, pageSize = 100, maxMillis = 8 * 60_000 } = options;
  const stopAt = Date.now() + maxMillis;
  const outOfTime = (): boolean => Date.now() >= stopAt;
  const result: Record<string, StepResult> = {};
  let failed = 0;
  for (const step of retentionSteps(now)) {
    if (outOfTime()) break;
    try {
      result[step.name] = await runStep(step, dryRun, pageSize, outOfTime);
      failed += result[step.name].failed;
    } catch (error) {
      failed++;
      logger.error("retention step failed", { step: step.name, code: errorCode(error) });
    }
  }
  logger.info(dryRun ? "retention counted" : "retention done", { ...result, outOfTime: outOfTime() });
  if (failed > 0) throw new Error(`retention: ${failed} failed`);
  return result;
}
