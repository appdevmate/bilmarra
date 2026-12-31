/**
 * What the dashboard shows (Phase 9, ADR 0013). Lists and pages return a
 * fixed set of fields: never contact details, delivery codes, shared numbers
 * or phone ids. A page with private text is written in the log first. Times
 * are milliseconds.
 */
import { AggregateQuerySnapshot, DocumentData, DocumentSnapshot, Query, Timestamp, Filter } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { isSuspendedStatus, statusRef } from "./account_status";
import { adminInput, adminLook, everybody, invalid, refuseOwn, requireAdmin, requireId, requireOneOf } from "./admin_guard";
import { ADMIN_LIMITS, OPEN_REQUEST_STATUSES, OPEN_TRIP_STATUSES, LATE_REPORT_DAYS, currentPolicy } from "./config";
import { EvidenceKind, evidencePath, isEvidenceSource, readPhoto } from "./evidence";
import { adminAuth, db } from "./firebase";
import { verificationRef } from "./identity";
import { currentWords } from "./moderation";
import { disputeRef, orderRef } from "./order_writes";
import { toDate } from "./public_trip";
import { enforceRateLimit } from "./rate_limit";
import { requestPhotoPath } from "./requests";
import { signalRef } from "./signals";
import { supportRef } from "./support";

const DAY_MS = 24 * 3600_000;
const QATAR_MS = 3 * 3600_000;
const ms = (value: unknown): number | null => toDate(value)?.getTime() ?? null;
const text = (value: unknown): string | null => (typeof value === "string" ? value : null);
const num = (value: unknown): number => Number(value ?? 0);
const notFound = (what: string): HttpsError => new HttpsError("not-found", `${what}-not-found`);
const count = async (query: Query): Promise<number> =>
  ((await query.count().get()) as AggregateQuerySnapshot<{ count: FirebaseFirestore.AggregateField<number> }>).data().count;

// --------------------------------------------------------------- overview

/** Start of the Qatar day (UTC+3, no summer time) that holds `at`. */
export const qatarDayStart = (at: number): number => Math.floor((at + QATAR_MS) / DAY_MS) * DAY_MS - QATAR_MS;

const RANGES = { 7: 1, 30: 1, 90: 7 } as const;

/** Buckets of 1 or 7 days that end today. */
export function buckets(days: 7 | 30 | 90, now: number): { from: number; to: number }[] {
  const step = RANGES[days] * DAY_MS;
  const end = qatarDayStart(now) + DAY_MS;
  return Array.from({ length: Math.ceil((days * DAY_MS) / step) }, (_, i) => i)
    .reverse()
    .map((i) => ({ from: end - (i + 1) * step, to: end - i * step }));
}

/** adminOverview: live counts (SPEC 24). Sample data is left out. */
export async function adminOverviewHandler(request: CallableRequest<unknown>, now: Date = new Date()): Promise<DocumentData> {
  const adminUid = await requireAdmin(request);
  const days = adminInput(request.data, ["days"]).days;
  if (days !== 7 && days !== 30 && days !== 90) throw invalid("days");
  await enforceRateLimit(adminUid, "adminRead", now);
  const firestore = db();
  const parts = buckets(days, now.getTime());
  const from = Timestamp.fromMillis(parts[0].from);
  const users = firestore.collection("users");
  // Real profiles have no isSample field, so sample ones are taken away.
  const realUsers = async (a: number, b: number): Promise<number> => {
    const within = (q: Query): Query =>
      q.where("createdAt", ">=", Timestamp.fromMillis(a)).where("createdAt", "<", Timestamp.fromMillis(b));
    const [all, sample] = await Promise.all([count(within(users)), count(within(users.where("isSample", "==", true)))]);
    return all - sample;
  };
  const realTrips = firestore.collection("trips").where("isSample", "==", false);
  const waiting = async (name: string, status: string, field: string): Promise<{ count: number; oldestAt: number | null }> => {
    const query = firestore.collection(name).where("status", "==", status);
    const [n, first] = await Promise.all([count(query), query.orderBy(field).limit(1).get()]);
    return { count: n, oldestAt: ms(first.docs[0]?.get(field)) };
  };
  const [allUsers, sampleUsers, posted, openTrips, newTrips, completed, invited, newUsers, problems, reports, support, identity, signals] =
    await Promise.all([
      count(users),
      count(users.where("isSample", "==", true)),
      realTrips
        .where("createdAt", ">=", Timestamp.fromMillis(now.getTime() - 30 * DAY_MS))
        .select("travelerId")
        .limit(5000)
        .get(),
      count(realTrips.where("status", "in", [...OPEN_TRIP_STATUSES])),
      count(realTrips.where("createdAt", ">=", from)),
      // Orders cannot be sample data: sample travelers cannot sign in.
      count(firestore.collection("orders").where("status", "==", "completed").where("closedAt", ">=", from)),
      count(firestore.collection("referrals").where("createdAt", ">=", from)),
      Promise.all(parts.map((p) => realUsers(p.from, p.to))),
      waiting("disputes", "open", "createdAt"),
      waiting("reports", "open", "createdAt"),
      waiting("support_requests", "waiting", "updatedAt"),
      waiting("traveler_verifications", "pending", "createdAt"),
      waiting("safety_signals", "open", "openedAt"),
    ]);
  return {
    days,
    totalUsers: allUsers - sampleUsers,
    activeTravelers: new Set(posted.docs.map((d) => String(d.get("travelerId")))).size,
    openTrips,
    newTrips,
    completedOrders: completed,
    joinedByInvite: invited,
    newUsers: parts.map((p, i) => ({ from: p.from, to: p.to, count: newUsers[i] })),
    waiting: { problems, reports, support, identity, signals },
  };
}

// ------------------------------------------------------------------ lists

const KINDS = ["signals", "reports", "problems", "users", "trips", "requests", "support", "identity", "log"] as const;
type Kind = (typeof KINDS)[number];

interface ListSpec {
  collection: string;
  /** Allowed values of `status`; the first one is a waiting queue. */
  statuses: readonly string[];
  /** Waiting work comes oldest first. */
  queue?: string;
  sort: string;
  people: readonly string[];
  row: (d: DocumentData) => DocumentData;
}

const summary = (r: DocumentData): DocumentData => {
  const trip = (r.tripSummary ?? {}) as DocumentData;
  return {
    itemName: text((r.item as DocumentData | undefined)?.name),
    placeName: (trip.placeName as DocumentData | undefined) ?? null,
    customerId: r.customerId as string,
    travelerId: r.travelerId as string,
    tripId: r.tripId as string,
    status: r.status as string,
    orderStatus: text(r.orderStatus),
    closeReason: text(r.closeReason),
  };
};

const LISTS: Record<Exclude<Kind, "users">, ListSpec> = {
  reports: {
    collection: "reports",
    statuses: ["open", "resolved", "dismissed"],
    queue: "open",
    sort: "createdAt",
    people: ["reportedUid"],
    row: (d) => ({
      targetType: d.targetType as string,
      targetId: d.targetId as string,
      reason: d.reason as string,
      source: d.source === "system" ? "system" : "person",
      reportedUid: text(d.reportedUid),
      status: d.status as string,
      late: d.status === "open" && (ms(d.createdAt) ?? 0) < Date.now() - LATE_REPORT_DAYS * DAY_MS,
    }),
  },
  // Phase 10 (D2): facts for an admin, nothing happens by itself.
  signals: {
    collection: "safety_signals",
    statuses: ["open", "looked"],
    queue: "open",
    sort: "openedAt",
    people: ["uid"],
    row: (d) => ({ uid: d.uid as string, status: d.status as string, signals: Array.isArray(d.signals) ? (d.signals as DocumentData[]) : [], lookedAt: ms(d.lookedAt) }),
  },
  problems: {
    collection: "disputes",
    statuses: ["open", "resolved"],
    queue: "open",
    sort: "createdAt",
    people: ["customerId", "travelerId"],
    row: (d) => ({
      orderId: d.orderId as string,
      customerId: d.customerId as string,
      travelerId: d.travelerId as string,
      byRole: d.byRole as string,
      reason: d.reason as string,
      status: d.status as string,
      resolution: text(d.resolution),
    }),
  },
  trips: {
    collection: "trips",
    statuses: ["published", "active", "completed", "cancelled", "expired"],
    sort: "createdAt",
    people: ["travelerId"],
    row: (d) => ({
      travelerId: d.travelerId as string,
      placeName: ((d.destination as DocumentData | undefined)?.name as DocumentData | undefined) ?? null,
      departureAt: ms(d.departureAt),
      status: d.status as string,
      acceptedRequests: num(d.acceptedRequests),
      isSample: d.isSample === true,
    }),
  },
  requests: {
    collection: "trip_requests",
    statuses: [
      ...OPEN_REQUEST_STATUSES,
      "rejected",
      "cancelled",
      "expired",
    ],
    sort: "createdAt",
    people: ["customerId", "travelerId"],
    row: summary,
  },
  support: {
    collection: "support_requests",
    statuses: ["waiting", "answered", "closed"],
    queue: "waiting",
    sort: "updatedAt",
    people: ["uid"],
    row: (d) => ({ uid: d.uid as string, topic: d.topic as string, status: d.status as string, orderId: text(d.orderId) }),
  },
  identity: {
    collection: "traveler_verifications",
    statuses: ["pending", "approved", "rejected", "revoked"],
    queue: "pending",
    sort: "createdAt",
    people: ["uid"],
    row: (d) => ({ uid: d.uid as string, status: d.status as string, reason: text(d.reason) }),
  },
  log: {
    collection: "admin_audit_logs",
    statuses: [],
    sort: "at",
    people: ["targetUids"],
    row: (d) => ({
      action: d.action as string,
      target: d.target as string,
      targetUids: Array.isArray(d.targetUids) ? (d.targetUids as string[]) : [],
      before: text(d.before),
      after: text(d.after),
      reason: text(d.reason),
      note: text(d.note),
    }),
  },
};
const ORDER_FILTERS = [
  "quote_accepted", "traveler_accepted", "shopping", "item_purchased", "ready_for_handover",
  "delivered", "customer_confirmed", "disputed", "completed",
] as const;

/** The admin's own app accounts, and the admin account itself. */
async function ownAccounts(adminUid: string): Promise<Set<string>> {
  const mine = await db().collection("admin_accounts").where("adminUid", "==", adminUid).get();
  return new Set([adminUid, ...mine.docs.map((d) => d.id)]);
}

/** Display names for the ids in the rows. */
async function namesOf(ids: (string | null | undefined)[]): Promise<Record<string, string | null>> {
  const unique = [...new Set(ids.filter((i): i is string => typeof i === "string" && i.length > 0))];
  if (unique.length === 0) return {};
  const docs = await db().getAll(...unique.map((id) => db().collection("users").doc(id)));
  return Object.fromEntries(docs.map((d) => [d.id, text(d.get("displayName"))]));
}

/**
 * adminList {kind, status?, userId?, from?, to?, search?, cursor?}: one page.
 * With a person, trips and requests show all statuses (fewer indexes).
 */
export async function adminListHandler(request: CallableRequest<unknown>, now: Date = new Date()): Promise<DocumentData> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["kind", "status", "userId", "from", "to", "search", "cursor"]);
  const kind = requireOneOf(data.kind, KINDS, "kind");
  const cursor = data.cursor === undefined || data.cursor === null ? null : requireId(data.cursor, "cursor");
  await enforceRateLimit(adminUid, "adminRead", now);
  if (kind === "users") return listUsers(adminUid, data.search, data.status, cursor);

  if (data.search !== undefined && data.search !== null) throw invalid("search");
  const spec = LISTS[kind];
  const userId = data.userId === undefined || data.userId === null ? null : requireId(data.userId, "userId");
  let query: Query = db().collection(spec.collection);
  let oldestFirst = false;
  if (userId !== null) {
    if ((await ownAccounts(adminUid)).has(userId)) throw new HttpsError("permission-denied", "own-content");
    const field = kind === "reports" ? "reportedUid" : kind === "trips" ? "travelerId" : null;
    if (kind === "requests") {
      const side = requireOneOf(data.status ?? "customerId", ["customerId", "travelerId"] as const, "status");
      query = query.where(side, "==", userId);
    } else if (kind === "log") query = query.where("targetUids", "array-contains", userId);
    else if (field) query = query.where(field, "==", userId);
    else throw invalid("userId");
  } else if (data.status !== undefined && data.status !== null) {
    if (kind === "requests" && (ORDER_FILTERS as readonly unknown[]).includes(data.status)) {
      query = query.where("orderStatus", "==", data.status);
    } else if (kind === "requests" && data.status === "expired") {
      // An expired order leaves its request "cancelled".
      query = query.where(Filter.or(Filter.where("status", "==", "expired"), Filter.where("orderStatus", "==", "expired")));
    } else {
      query = query.where("status", "==", requireOneOf(data.status, spec.statuses, "status"));
      oldestFirst = data.status === spec.queue;
    }
  }
  for (const [key, op] of [["from", ">="], ["to", "<"]] as const) {
    const value = data[key];
    if (value === undefined || value === null) continue;
    if (typeof value !== "number" || !Number.isInteger(value) || value < 0) throw invalid(key);
    query = query.where(spec.sort, op, Timestamp.fromMillis(value));
  }
  query = query.orderBy(spec.sort, oldestFirst ? "asc" : "desc");
  if (cursor) {
    const last = await db().collection(spec.collection).doc(cursor).get();
    if (!last.exists) throw invalid("cursor");
    query = query.startAfter(last);
  }
  // A report about the admin's own app account, or made by it, shows only
  // that it exists (another admin decides it). The same for its log rows.
  const own = kind === "reports" || kind === "signals" || kind === "log" ? await ownAccounts(adminUid) : new Set<string>();
  const isOwn = (d: DocumentSnapshot): boolean =>
    kind === "reports"
      ? own.has(String(d.get("reportedUid"))) || own.has(String(d.get("reporterId")))
      : kind === "signals"
        ? own.has(d.id)
        : [...((d.get("targetUids") as string[] | undefined) ?? []), ...((d.get("hiddenFor") as string[] | undefined) ?? [])].some((u) =>
          own.has(u),
        );
  // An order that ran out of time leaves its request "cancelled": it is in
  // the "expired" list only. A page can be shorter, the next one is right.
  const wrongList = (d: DocumentSnapshot): boolean =>
    kind === "requests" && data.status === "cancelled" && d.get("orderStatus") === "expired";
  // A page with only hidden rows is skipped: it has nothing to show.
  let page = await query.limit(ADMIN_LIMITS.page + 1).get();
  while (page.size > ADMIN_LIMITS.page && page.docs.slice(0, ADMIN_LIMITS.page).every((d) => isOwn(d) || wrongList(d))) {
    page = await query.startAfter(page.docs[ADMIN_LIMITS.page - 1]).limit(ADMIN_LIMITS.page + 1).get();
  }
  const docs = page.docs.slice(0, ADMIN_LIMITS.page);
  const open = docs.filter((d) => !isOwn(d));
  const names = await namesOf(
    open.flatMap((d) => spec.people.flatMap((p) => (p === "targetUids" ? ((d.get(p) as string[] | undefined) ?? []) : text(d.get(p))))),
  );
  return {
    rows: docs.filter((d) => !wrongList(d)).map((d) =>
      isOwn(d) ? { id: null, own: true, at: ms(d.get(spec.sort)) } : { id: d.id, at: ms(d.get(spec.sort)), ...spec.row(d.data()) },
    ),
    names,
    // Never the id of a hidden row. Such a row can come again on the next page.
    next: page.size > ADMIN_LIMITS.page && open.length > 0 ? open[open.length - 1].id : null,
  };
}

/** Qatar numbers can be typed without +974. */
function phoneFrom(search: string): string | null {
  const digits = search.replace(/[\s()-]/g, "");
  if (/^\+\d{8,15}$/.test(digits)) return digits;
  return /^\d{8}$/.test(digits) ? `+974${digits}` : null;
}

async function userRows(profiles: DocumentSnapshot[]): Promise<DocumentData[]> {
  const found = profiles.filter((p) => p.exists);
  if (found.length === 0) return [];
  const statuses = await db().getAll(...found.map((p) => statusRef(p.id)));
  return found.map((p, i) => ({
    id: p.id,
    displayName: text(p.get("displayName")),
    city: text(p.get("city")),
    verificationLevel: num(p.get("verificationLevel")),
    isTrustedTraveler: p.get("isTrustedTraveler") === true,
    completedOrders: num(p.get("completedOrders")),
    isSample: p.get("isSample") === true,
    suspended: isSuspendedStatus(statuses[i]),
    at: ms(p.get("createdAt")),
  }));
}

async function listUsers(adminUid: string, search: unknown, status: unknown, cursor: string | null): Promise<DocumentData> {
  const users = db().collection("users");
  if (typeof search === "string" && search.trim().length > 0) {
    const q = search.trim();
    if (q.length > 100) throw invalid("search");
    const phone = phoneFrom(q);
    if (q.includes("@") || phone) {
      // The log says how, never the address or number.
      await adminLook({ adminUid, action: phone ? "search_by_phone" : "search_by_email", target: "users" });
      const account = await (phone ? adminAuth().getUserByPhoneNumber(phone) : adminAuth().getUserByEmail(q)).catch(() => null);
      return { rows: account ? await userRows([await users.doc(account.uid).get()]) : [], next: null };
    }
    const byId = /^[A-Za-z0-9_-]{1,128}$/.test(q) ? await users.doc(q).get() : null;
    const byName = await users.orderBy("displayName").startAt(q).endAt(`${q}\uf8ff`).limit(ADMIN_LIMITS.page).get();
    const docs = [...(byId?.exists ? [byId] : []), ...byName.docs.filter((d) => d.id !== byId?.id)];
    return { rows: await userRows(docs), next: null };
  }
  if (search !== undefined && search !== null && typeof search !== "string") throw invalid("search");
  if (status !== undefined && status !== null && status !== "suspended") throw invalid("status");
  let query: Query =
    status === "suspended"
      ? db().collection("account_status").where("suspended", "==", true).orderBy("updatedAt", "desc")
      : users.orderBy("createdAt", "desc");
  if (cursor) {
    const last = await (status === "suspended" ? statusRef(cursor) : users.doc(cursor)).get();
    if (!last.exists) throw invalid("cursor");
    query = query.startAfter(last);
  }
  const page = await query.limit(ADMIN_LIMITS.page + 1).get();
  const docs = page.docs.slice(0, ADMIN_LIMITS.page);
  const profiles =
    status === "suspended" && docs.length > 0 ? await db().getAll(...docs.map((d) => users.doc(d.id))) : (docs as DocumentSnapshot[]);
  return { rows: await userRows(profiles), next: page.size > ADMIN_LIMITS.page ? docs[docs.length - 1].id : null };
}

// ------------------------------------------------------------------ pages

/** Chat copies: who, what, when. `photo` is the index for adminGetPhoto. */
const evidenceRows = (messages: unknown): DocumentData[] =>
  (Array.isArray(messages) ? (messages as DocumentData[]) : [])
    .map((m, index) => ({
      senderId: text(m.senderId),
      kind: text(m.kind),
      text: text(m.text),
      scores: (m.scores as DocumentData | undefined) ?? null,
      at: ms(m.createdAt),
      photo: isEvidenceSource(m.photoPath) ? index : null,
    }))
    .reverse();

async function personCard(uid: string | null): Promise<DocumentData | null> {
  if (!uid) return null;
  const [profile, status] = await Promise.all([db().collection("users").doc(uid).get(), statusRef(uid).get()]);
  return {
    uid,
    displayName: text(profile.get("displayName")),
    deleted: !profile.exists,
    suspended: isSuspendedStatus(status),
    verificationLevel: num(profile.get("verificationLevel")),
    createdAt: ms(profile.get("createdAt")),
  };
}

type Loader = (id: string) => Promise<{ people: unknown[]; load: () => Promise<DocumentData> }>;

const PAGES: Record<string, { loader: Loader; private: boolean; collection: string }> = {
  report: { loader: reportPage, private: true, collection: "reports" },
  problem: { loader: problemPage, private: true, collection: "disputes" },
  request: { loader: requestPage, private: true, collection: "trip_requests" },
  support: { loader: supportPage, private: true, collection: "support_requests" },
  identity: { loader: identityPage, private: true, collection: "traveler_verifications" },
  user: { loader: userPage, private: false, collection: "users" },
  trip: { loader: tripPage, private: false, collection: "trips" },
  settings: { loader: settingsPage, private: false, collection: "app_settings" },
};
const PAGE_KINDS = ["report", "problem", "request", "support", "identity", "user", "trip", "settings"] as const;

/** adminGet {kind, id}: one page. Private pages are logged before reading. */
export async function adminGetHandler(request: CallableRequest<unknown>, now: Date = new Date()): Promise<DocumentData> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["kind", "id"]);
  const kind = requireOneOf(data.kind, PAGE_KINDS, "kind");
  const id = requireId(data.id, "id");
  await enforceRateLimit(adminUid, "adminRead", now);
  const page = PAGES[kind];
  const found = await page.loader(id);
  if (page.private || kind === "user") await refuseOwn(null, adminUid, found.people);
  if (page.private) {
    const about = text(found.people.find((p) => typeof p === "string"));
    // Not for a report: its reporter must not show in the log.
    const both = kind === "problem" || kind === "request";
    await adminLook({
      adminUid,
      action: `view_${kind}`,
      target: `${page.collection}/${id}`,
      targetUid: about,
      ...(both ? { targetUids: everybody(found.people) } : {}),
      ...(kind === "report" ? { hiddenFor: everybody([found.people[1]]) } : {}),
    });
  }
  return { id, ...(await found.load()) };
}

async function reportPage(id: string): ReturnType<Loader> {
  const r = (await db().collection("reports").doc(id).get()).data();
  if (!r) throw notFound("report");
  // Trip reports from before Phase 9 have no person: read the trip.
  const reported =
    text(r.reportedUid) ??
    (r.targetType === "trip" ? text((await db().collection("trips").doc(String(r.targetId)).get()).get("travelerId")) : null);
  return {
    people: [reported, r.reporterId],
    load: async () => {
      const about = reported ? await db().collection("reports").where("reportedUid", "==", reported).limit(200).get() : null;
      const reporterIds = [...new Set((about?.docs ?? []).map((d) => text(d.get("reporterId"))).filter((u) => u !== null))];
      const reporters = await Promise.all(reporterIds.slice(0, 20).map(personCard));
      return {
        targetType: r.targetType as string,
        targetId: r.targetId as string,
        reason: r.reason as string,
        note: text(r.note),
        words: Array.isArray(r.words) ? (r.words as string[]) : [],
        source: r.source === "system" ? "system" : "person",
        status: r.status as string,
        createdAt: ms(r.createdAt),
        decidedAt: ms(r.decidedAt),
        reporter: await personCard(text(r.reporterId)),
        reported: await personCard(reported),
        // Different people, with the age of their accounts. A number only.
        differentReporters: reporterIds.length,
        reporterCreatedAt: reporters.map((p) => (p?.createdAt as number | null | undefined) ?? null),
        evidence: evidenceRows(r.evidence),
        reviewState:
          r.targetType === "review" ? text((await db().collection("reviews").doc(String(r.targetId)).get()).get("state")) : null,
      };
    },
  };
}

async function eventsOf(orderId: string): Promise<DocumentData[]> {
  const events = await orderRef(orderId).collection("events").orderBy("version").limit(50).get();
  return events.docs.map((e) => ({ from: text(e.get("from")), to: text(e.get("to")), byRole: text(e.get("byRole")), at: ms(e.get("at")) }));
}

async function problemPage(id: string): ReturnType<Loader> {
  const d = (await disputeRef(id).get()).data();
  if (!d) throw notFound("problem");
  const orderId = String(d.orderId);
  return {
    people: [d.customerId, d.travelerId],
    load: async () => {
      const kept = disputeRef(id).collection("private");
      const [order, item, evidence, later, customerSide, travelerSide, customer, traveler, events] = await Promise.all([
        orderRef(orderId).get(),
        db().collection("trip_requests").doc(orderId).get(),
        kept.doc("evidence").get(),
        kept.doc("evidence_at_deletion").get(),
        kept.doc("statement_customer").get(),
        kept.doc("statement_traveler").get(),
        personCard(String(d.customerId)),
        personCard(String(d.travelerId)),
        eventsOf(orderId),
      ]);
      const side = (s: DocumentSnapshot): DocumentData | null =>
        s.exists ? { reason: text(s.get("reason")), note: text(s.get("note")), at: ms(s.get("createdAt")) } : null;
      const opened = { reason: text(d.reason), note: text(d.note), at: ms(d.createdAt) };
      return {
        orderId,
        status: d.status as string,
        resolution: text(d.resolution),
        byRole: d.byRole as string,
        reason: d.reason as string,
        createdAt: ms(d.createdAt),
        resolvedAt: ms(d.resolvedAt),
        customer,
        traveler,
        customerSide: d.byRole === "customer" ? opened : side(customerSide),
        travelerSide: d.byRole === "traveler" ? opened : side(travelerSide),
        orderStatus: text(order.get("status")),
        fromStatus: text((order.get("dispute") as DocumentData | null | undefined)?.fromStatus),
        agreedFeeQar: num(order.get("agreedFeeQar")),
        item: itemOf(item.data()),
        events,
        evidence: evidenceRows(evidence.get("messages")),
        evidenceAtDeletion: evidenceRows(later.get("messages")),
      };
    },
  };
}

const itemOf = (r: DocumentData | undefined): DocumentData => {
  const item = (r?.item ?? {}) as DocumentData;
  return {
    name: text(item.name),
    description: text(item.description),
    brand: text(item.brand),
    url: text(item.url),
    quantity: num(item.quantity),
    hasPhoto: typeof item.imagePath === "string",
    estimatedPriceQar: num(r?.estimatedPriceQar),
    maxBudgetQar: num(r?.maxBudgetQar),
    instructions: text(r?.instructions),
  };
};

async function requestPage(id: string): ReturnType<Loader> {
  const snap = await db().collection("trip_requests").doc(id).get();
  const r = snap.data();
  if (!r) throw notFound("request");
  return {
    people: [r.customerId, r.travelerId],
    load: async () => {
      const [order, offers, customer, traveler, events] = await Promise.all([
        orderRef(id).get(),
        snap.ref.collection("offers").orderBy("createdAt").limit(20).get(),
        personCard(String(r.customerId)),
        personCard(String(r.travelerId)),
        eventsOf(id),
      ]);
      const meeting = order.get("meetingPoint") as DocumentData | null | undefined;
      const dispute = order.get("dispute") as DocumentData | null | undefined;
      return {
        ...summary(r),
        createdAt: ms(r.createdAt),
        closedAt: ms(r.closedAt),
        customer,
        traveler,
        item: itemOf(r),
        deliveryMethod: text(r.deliveryMethod),
        agreedFeeQar: typeof r.agreedFeeQar === "number" ? r.agreedFeeQar : null,
        deadlineAt: ms(order.get("deadlineAt")),
        disputeId: text(dispute?.id),
        meetingPoint: meeting
          ? { placeName: (meeting.placeName as DocumentData | undefined) ?? null, address: text(meeting.address), note: text(meeting.note), meetAt: ms(meeting.meetAt) }
          : null,
        offers: offers.docs.map((o) => ({
          byRole: text(o.get("byRole")),
          feeQar: num(o.get("feeQar")),
          note: text(o.get("note")),
          status: text(o.get("status")),
          at: ms(o.get("createdAt")),
        })),
        events,
      };
    },
  };
}

async function supportPage(id: string): ReturnType<Loader> {
  const t = (await supportRef(id).get()).data();
  if (!t) throw notFound("support");
  return {
    people: [t.uid],
    load: async () => {
      const messages = await supportRef(id).collection("messages").orderBy("createdAt").limit(50).get();
      return {
        topic: t.topic as string,
        status: t.status as string,
        orderId: text(t.orderId),
        createdAt: ms(t.createdAt),
        person: await personCard(String(t.uid)),
        messages: messages.docs.map((m) => ({ byRole: text(m.get("byRole")), text: text(m.get("text")), at: ms(m.get("createdAt")) })),
      };
    },
  };
}

async function identityPage(id: string): ReturnType<Loader> {
  const v = (await verificationRef(id).get()).data();
  if (!v) throw notFound("identity");
  return {
    people: [id],
    load: async () => {
      const review = await verificationRef(id).collection("private").doc("review").get();
      return {
        status: v.status as string,
        reason: text(v.reason),
        createdAt: ms(v.createdAt),
        decidedAt: ms(v.decidedAt),
        provider: text(review.get("provider")),
        person: await personCard(id),
      };
    },
  };
}

async function userPage(uid: string): ReturnType<Loader> {
  const profile = await db().collection("users").doc(uid).get();
  if (!profile.exists) throw notFound("user");
  return {
    people: [uid],
    load: async () => {
      const c = (name: string): Query => db().collection(name);
      const [status, verification, trips, asCustomer, asTraveler, cancelledC, cancelledT, disputesC, disputesT, blockedBy, reports, sanctions, pairs, signal] =
        await Promise.all([
          statusRef(uid).get(),
          verificationRef(uid).get(),
          count(c("trips").where("travelerId", "==", uid)),
          count(c("trip_requests").where("customerId", "==", uid)),
          count(c("trip_requests").where("travelerId", "==", uid)),
          count(c("orders").where("customerId", "==", uid).where("status", "==", "cancelled")),
          count(c("orders").where("travelerId", "==", uid).where("status", "==", "cancelled")),
          c("disputes").where("customerId", "==", uid).select("openedBy").limit(500).get(),
          c("disputes").where("travelerId", "==", uid).select("openedBy").limit(500).get(),
          count(c("blocks").where("blockedUid", "==", uid)),
          c("reports").where("reportedUid", "==", uid).select("reporterId", "status").limit(500).get(),
          c("sanctions").where("uid", "==", uid).get(),
          mostOrdersWithOnePerson(uid),
          signalRef(uid).get(),
        ]);
      const disputes = [...disputesC.docs, ...disputesT.docs];
      return {
        displayName: text(profile.get("displayName")),
        bio: text(profile.get("bio")),
        city: text(profile.get("city")),
        hasPhoto: typeof profile.get("photoPath") === "string",
        isSample: profile.get("isSample") === true,
        createdAt: ms(profile.get("createdAt")),
        verificationLevel: num(profile.get("verificationLevel")),
        identityStatus: text(verification.get("status")),
        isTrustedTraveler: profile.get("isTrustedTraveler") === true,
        ratingAvg: num(profile.get("ratingAvg")),
        ratingCount: num(profile.get("ratingCount")),
        customerRatingAvg: num(profile.get("customerRatingAvg")),
        customerRatingCount: num(profile.get("customerRatingCount")),
        suspended: isSuspendedStatus(status),
        suspensionReason: isSuspendedStatus(status) ? text(status.get("reason")) : null,
        cleanupDone: isSuspendedStatus(status) ? status.get("cleanupDone") === true : null,
        // Facts only (SPEC 6, 21): no score, and nothing happens by itself.
        facts: {
          trips,
          requestsAsCustomer: asCustomer,
          requestsAsTraveler: asTraveler,
          completedOrders: num(profile.get("completedOrders")),
          cancelledOrders: cancelledC + cancelledT,
          problemsOpenedByThem: disputes.filter((d) => d.get("openedBy") === uid).length,
          problemsOpenedByOthers: disputes.filter((d) => typeof d.get("openedBy") === "string" && d.get("openedBy") !== uid).length,
          blockedByOthers: blockedBy,
          reports: reports.size,
          openReports: reports.docs.filter((d) => d.get("status") === "open").length,
          differentReporters: new Set(reports.docs.map((d) => text(d.get("reporterId"))).filter((r) => r !== null)).size,
          mostOrdersWithOnePerson: pairs,
        },
        signals: (signal.get("signals") as DocumentData[] | undefined) ?? [],
        signalStatus: text(signal.get("status")),
        lookedAt: ms(signal.get("lookedAt")),
        sanctions: sanctions.docs
          .map((s) => ({ action: text(s.get("action")), reason: text(s.get("reason")), note: text(s.get("note")), at: ms(s.get("at")) }))
          .sort((a, b) => (b.at ?? 0) - (a.at ?? 0)),
      };
    },
  };
}

/** A hint for fake orders between friends (BLM-R-0028). Newest 300 per side. */
async function mostOrdersWithOnePerson(uid: string): Promise<number> {
  const seen = new Map<string, number>();
  for (const [mine, other] of [["customerId", "travelerId"], ["travelerId", "customerId"]] as const) {
    const orders = await db().collection("orders").where(mine, "==", uid).where("status", "==", "completed").select(other).limit(300).get();
    for (const o of orders.docs) seen.set(String(o.get(other)), (seen.get(String(o.get(other))) ?? 0) + 1);
  }
  return Math.max(0, ...seen.values());
}

async function tripPage(id: string): ReturnType<Loader> {
  const t = (await db().collection("trips").doc(id).get()).data();
  if (!t) throw notFound("trip");
  return {
    people: [t.travelerId],
    load: async () => {
      const requests = await db().collection("trip_requests").where("tripId", "==", id).limit(50).get();
      const row = LISTS.trips.row(t);
      return {
        ...row,
        createdAt: ms(t.createdAt),
        expectedReturnAt: ms(t.expectedReturnAt),
        startArea: ((t.startArea as DocumentData | undefined)?.name as DocumentData | undefined) ?? null,
        minServiceFeeQar: num(t.minServiceFeeQar),
        maxRequests: num((t.capacity as DocumentData | undefined)?.maxRequests),
        notes: text(t.notes),
        cancelledBy: text(t.cancelledBy),
        traveler: await personCard(String(t.travelerId)),
        requests: requests.docs.map((r) => ({ id: r.id, ...summary(r.data()) })),
        names: await namesOf(requests.docs.map((r) => String(r.get("customerId")))),
      };
    },
  };
}

async function settingsPage(id: string): ReturnType<Loader> {
  if (id !== "public") throw notFound("settings");
  const [settings, words] = await Promise.all([db().collection("app_settings").doc("public").get(), currentWords()]);
  return {
    people: [],
    load: () =>
      Promise.resolve({
        referralEnabled: settings.get("referralEnabled") !== false,
        // Off until a legal review; no callable can switch them on.
        internationalTripsEnabled: settings.get("internationalTripsEnabled") === true,
        restrictedCategoriesEnabled: settings.get("restrictedCategoriesEnabled") === true,
        policyVersions: currentPolicy(settings.get("policyVersions")),
        ...words,
      }),
  };
}

// ------------------------------------------------------------------ photo

/**
 * adminGetPhoto {kind, id, index?}: the picture itself, logged first. The
 * server finds the path in the document; a path from the caller is never
 * used, and upload slots can never be reached.
 */
export async function adminGetPhotoHandler(
  request: CallableRequest<unknown>,
  now: Date = new Date(),
): Promise<{ base64: string; contentType: "image/jpeg" }> {
  const adminUid = await requireAdmin(request);
  const data = adminInput(request.data, ["kind", "id", "index"]);
  const kind = requireOneOf(data.kind, ["report", "problem", "problem_at_deletion", "item", "profile"] as const, "kind");
  const id = requireId(data.id, "id");
  const needsIndex = kind !== "item" && kind !== "profile";
  if (needsIndex !== (data.index !== undefined && data.index !== null)) throw invalid("index");
  const index = needsIndex ? data.index : 0;
  if (typeof index !== "number" || !Number.isInteger(index) || index < 0 || index > 100) throw invalid("index");
  await enforceRateLimit(adminUid, "adminPhoto", now);

  const photoNotFound = notFound("photo");
  let people: unknown[];
  let paths: string[];
  let target: string;
  if (kind === "item") {
    const r = (await db().collection("trip_requests").doc(id).get()).data();
    if (!r || (r.item as DocumentData | undefined)?.imagePath !== requestPhotoPath(id)) throw photoNotFound;
    people = [r.customerId, r.travelerId];
    paths = [requestPhotoPath(id)];
    target = `trip_requests/${id}`;
  } else if (kind === "profile") {
    const path: unknown = (await db().collection("users").doc(id).get()).get("photoPath");
    if (path !== `users/${id}/avatar.jpg`) throw photoNotFound;
    people = [id];
    paths = [path];
    target = `users/${id}`;
  } else {
    const isReport = kind === "report";
    const doc = (await (isReport ? db().collection("reports").doc(id) : disputeRef(id)).get()).data();
    if (!doc) throw photoNotFound;
    const list: unknown = isReport
      ? doc.evidence
      : (await disputeRef(id).collection("private").doc(kind === "problem" ? "evidence" : "evidence_at_deletion").get()).get("messages");
    const source: unknown = Array.isArray(list) ? (list[index] as DocumentData | undefined)?.photoPath : undefined;
    if (!isEvidenceSource(source)) throw photoNotFound;
    people = isReport ? [doc.reportedUid, doc.reporterId] : [doc.customerId, doc.travelerId];
    const folder: EvidenceKind = isReport ? "reports" : "disputes";
    // The kept copy first. A profile photo can have changed since.
    paths = [evidencePath(folder, id, source), source];
    target = `${folder}/${id}`;
  }
  await refuseOwn(null, adminUid, people);
  await adminLook({
    adminUid,
    action: "view_photo",
    target,
    targetUid: text(people[0]),
    // Not for a report: its reporter must not show in the log.
    ...(kind === "report" ? { hiddenFor: everybody([people[1]]) } : { targetUids: everybody(people) }),
  });
  for (const path of paths) {
    const photo = await readPhoto(path);
    if (photo) return { base64: photo.toString("base64"), contentType: "image/jpeg" };
  }
  throw photoNotFound;
}
