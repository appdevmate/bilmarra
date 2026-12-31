/**
 * Phase 10: one matrix for every Firestore collection and every storage path
 * (docs/plans/phase-10-plan.md, section 3). Each row says who may do what;
 * everything that is not in the row must be refused. A path that is in the
 * rules or in docs/data-model.md but not here fails the test.
 */
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

import { RulesTestEnvironment, initializeTestEnvironment } from "@firebase/rules-unit-testing";
import {
  Firestore,
  QueryConstraint,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  limit,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} from "firebase/firestore";
import { deleteObject, getBytes, ref, uploadBytes } from "firebase/storage";
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest";

const RULES = readFileSync(resolve(__dirname, "../../firestore.rules"), "utf8");
const STORAGE_RULES = readFileSync(resolve(__dirname, "../../storage.rules"), "utf8");
const DATA_MODEL = readFileSync(resolve(__dirname, "../../docs/data-model.md"), "utf8");

/**
 * guest: not signed in. nophone: a profile without a confirmed phone.
 * stranger: a normal person with nothing to do with the document.
 * cust and trav: the two people. gone: a suspended person with a phone who
 * is also the owner of the rows marked so. admin: the dashboard's claim.
 */
const WHO = ["guest", "nophone", "stranger", "cust", "trav", "suspended", "admin"] as const;
type Who = (typeof WHO)[number];
const EVERYONE: Who[] = [...WHO];
const SIGNED_IN = EVERYONE.filter((w) => w !== "guest");
const PARTIES: Who[] = ["cust", "trav"];
const CUST: Who[] = ["cust"];

const TOKENS: Record<Exclude<Who, "guest">, Record<string, unknown>> = {
  nophone: {},
  stranger: { phone_number: "+97455500001" },
  cust: { phone_number: "+97455500002" },
  trav: { phone_number: "+97455500003" },
  suspended: { phone_number: "+97455500004" },
  // An admin account has no phone and no profile.
  admin: { admin: true, email_verified: true },
};

interface Row {
  /** A document the test makes. */
  path: string;
  data?: Record<string, unknown>;
  get?: Who[];
  list?: Who[];
  /** The filter the app uses, for the person who asks. */
  filter?: (uid: string) => QueryConstraint[];
  max?: number;
  /** The best change the app could try: only the named people succeed. */
  update?: { who: Who[]; change: () => Record<string, unknown> };
  create?: { who: Who[]; path: (uid: string) => string; data: (uid: string) => Record<string, unknown> };
  delete?: Who[];
}

const both = { customerId: "cust", travelerId: "trav", participantIds: ["cust", "trav"] };
const mine = (uid: string): QueryConstraint[] => [where("uid", "==", uid)];
const inIt = (uid: string): QueryConstraint[] => [where("participantIds", "array-contains", uid)];
const asCustomer = (uid: string): QueryConstraint[] => [where(uid === "trav" ? "travelerId" : "customerId", "==", uid)];
const visible = (): QueryConstraint[] => [where("status", "in", ["published", "active"])];
const place = (uid: string): Record<string, unknown> => ({
  uid, label: "Home", areaId: "doha", createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
});

/** Key: the path in the rules and in data-model.md, with {id} for every id. */
const ROWS: Record<string, Row> = {
  "users/{id}": { path: "users/cust", get: SIGNED_IN },
  "user_private/{id}": {
    path: "user_private/cust",
    data: { preferredLanguage: "ar", phone: "+97455500002" },
    get: CUST,
    update: { who: CUST, change: () => ({ preferredLanguage: "en", updatedAt: serverTimestamp() }) },
  },
  "traveler_verifications/{id}": { path: "traveler_verifications/cust", data: { uid: "cust", status: "pending" }, get: CUST },
  "trips/{id}": { path: "trips/t1", data: { travelerId: "trav", status: "published" }, get: ["stranger", "cust", "trav"], list: ["stranger", "cust", "trav"], filter: visible, max: 20 },
  "trips_public/{id}": { path: "trips_public/t1", data: { travelerId: "trav", status: "published" }, get: EVERYONE, list: EVERYONE, filter: visible, max: 20 },
  "places/{id}": { path: "places/p1", get: EVERYONE, list: EVERYONE, max: 100 },
  "trip_requests/{id}": { path: "trip_requests/r1", data: both, get: PARTIES, list: PARTIES, filter: asCustomer, max: 20 },
  "trip_requests/{id}/offers/{id}": { path: "trip_requests/r1/offers/o1", get: PARTIES, list: PARTIES, max: 20 },
  "orders/{id}": { path: "orders/r1", data: both, get: PARTIES, list: PARTIES, filter: asCustomer, max: 20 },
  "orders/{id}/events/{id}": { path: "orders/r1/events/1", get: PARTIES, list: PARTIES, max: 50 },
  "conversations/{id}": { path: "conversations/r1", data: both, get: PARTIES, list: PARTIES, filter: inIt, max: 20 },
  "conversations/{id}/messages/{id}": { path: "conversations/r1/messages/m1", data: { senderId: "cust" }, get: PARTIES, list: PARTIES, max: 50 },
  "conversations/{id}/shared_phones/{id}": { path: "conversations/r1/shared_phones/cust", get: PARTIES, list: PARTIES, max: 2 },
  "chat_state/{id}": { path: "chat_state/cust", get: CUST },
  "blocks/{id}": { path: "blocks/cust_trav", data: { uid: "cust", blockedUid: "trav" }, get: CUST, list: CUST, filter: mine, max: 200 },
  "reviews/{id}": {
    path: "reviews/r1_customer", data: { state: "published", fromUid: "cust", toUid: "trav" },
    get: SIGNED_IN, list: SIGNED_IN, filter: () => [where("state", "==", "published")], max: 20,
  },
  "notifications/{id}": {
    path: "notifications/n1", data: { uid: "cust", readAt: null }, get: CUST, list: CUST, filter: mine, max: 30,
    update: { who: CUST, change: () => ({ readAt: serverTimestamp() }) },
  },
  "disputes/{id}": { path: "disputes/d1", data: { openedBy: "cust", ...both }, get: CUST },
  "support_requests/{id}": { path: "support_requests/s1", data: { uid: "cust" }, get: CUST, list: CUST, filter: mine, max: 20 },
  "support_requests/{id}/messages/{id}": { path: "support_requests/s1/messages/m1", get: CUST, list: CUST, max: 50 },
  "favorites/{id}": { path: "favorites/cust_trip_t1", data: { uid: "cust" }, get: CUST, list: CUST, filter: mine },
  "app_settings/{id}": { path: "app_settings/public", get: EVERYONE, list: EVERYONE },
  "saved_locations/{id}": {
    path: "saved_locations/cust_0", data: { uid: "cust", label: "Home", areaId: "doha" },
    get: CUST, list: CUST, filter: mine, delete: CUST,
    update: { who: CUST, change: () => ({ label: "Work", updatedAt: serverTimestamp() }) },
    // For their own slot. A suspended person and an admin (no profile) cannot.
    create: { who: ["nophone", "stranger", "cust", "trav"], path: (uid) => `saved_locations/${uid}_1`, data: place },
  },
};

/** Nobody reads or writes these. The data tries to look like the person's own. */
const SERVER_ONLY = [
  "order_secrets/{id}", "rating_votes/{id}", "traveler_stats/{id}", "trust_pairs/{id}", "push_devices/{id}", "push_claims/{id}",
  "push_log/{id}", "alert_counts/{id}", "invite_codes/{id}", "referrals/{id}", "disputes/{id}/private/{id}", "reports/{id}",
  "favorite_counts/{id}", "rate_limits/{id}", "audit_log/{id}", "account_deletions/{id}", "admin_audit_logs/{id}",
  "admin_accounts/{id}", "account_status/{id}", "sanctions/{id}", "moderation/{id}", "rejoin_blocks/{id}", "safety_signals/{id}", "safety_counts/{id}",
  "traveler_verifications/{id}/private/{id}",
];
for (const key of SERVER_ONLY) {
  let n = 0;
  ROWS[key] = {
    path: key.replaceAll("{id}", () => (n++ === 0 ? "cust" : "x1")),
    data: { uid: "cust", openedBy: "cust", reporterId: "cust", ...both },
    filter: mine,
  };
}

let env: RulesTestEnvironment;
const context = (who: Who): ReturnType<RulesTestEnvironment["unauthenticatedContext"]> =>
  who === "guest" ? env.unauthenticatedContext() : env.authenticatedContext(who, TOKENS[who]);
/** One client per person: a new one for each question makes the run slow. */
const stores = new Map<Who, Firestore>();
function store(who: Who): Firestore {
  if (!stores.has(who)) stores.set(who, context(who).firestore() as unknown as Firestore);
  return stores.get(who)!;
}

/** Only a refusal by the rules counts as "no": any other error is a mistake in the test. */
async function allowed(action: Promise<unknown>): Promise<boolean> {
  try {
    await action;
    return true;
  } catch (error) {
    const code = String((error as { code?: string }).code);
    if (["permission-denied", "storage/unauthorized", "storage/unauthenticated"].includes(code)) return false;
    throw error;
  }
}
/** One after the other: writes to one document at the same time wait for each other's lock. */
async function whoMay(action: (who: Who, uid: string) => Promise<unknown>): Promise<Who[]> {
  const yes: Who[] = [];
  for (const who of WHO) if (await allowed(action(who, who))) yes.push(who);
  return yes;
}
const sorted = (list: Who[] = []): Who[] => WHO.filter((w) => list.includes(w));

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-bilmarra",
    firestore: { rules: RULES },
    storage: { rules: STORAGE_RULES },
  });
});
afterAll(async () => {
  await env.clearStorage();
  await env.cleanup();
});

const seed = (write: (db: Firestore) => Promise<unknown>): Promise<void> =>
  env.withSecurityRulesDisabled(async (ctx) => {
    await write(ctx.firestore() as unknown as Firestore);
  });
beforeEach(async () => {
  await env.clearFirestore();
  await seed(async (db) => {
    for (const uid of ["nophone", "stranger", "cust", "trav", "suspended"]) await setDoc(doc(db, `users/${uid}`), { displayName: uid });
    await setDoc(doc(db, "account_status/suspended"), { suspended: true });
    // Parents of the subcollections.
    await setDoc(doc(db, "trip_requests/r1"), { ...both, item: { imagePath: "request_photos/r1.jpg" } });
    await setDoc(doc(db, "orders/r1"), both);
    await setDoc(doc(db, "conversations/r1"), both);
    await setDoc(doc(db, "support_requests/s1"), { uid: "cust" });
    await setDoc(doc(db, "disputes/cust"), { openedBy: "cust", ...both });
  });
});

/** Full paths of the `match` blocks (nesting comes from the indentation). */
function matchPaths(rules: string): string[] {
  const stack: { indent: number; path: string }[] = [];
  const found: string[] = [];
  for (const line of rules.split("\n")) {
    const m = /^(\s*)match (\/\S+) \{/.exec(line);
    if (!m || m[2].includes("/documents") || m[2].startsWith("/b/")) continue;
    const indent = m[1].length;
    while (stack.length > 0 && stack[stack.length - 1].indent >= indent) stack.pop();
    const path = (stack.at(-1)?.path ?? "") + m[2];
    stack.push({ indent, path });
    if (!path.includes("=**")) found.push(path.slice(1));
  }
  return found;
}
const plain = (path: string): string => path.replace(/\{[^}]+\}/g, "{id}").replace("app_settings/{doc}", "app_settings/{id}");

describe("every Firestore collection x every kind of person", () => {
  it("the matrix has every path of the rules and of the data model", () => {
    const inRules = matchPaths(RULES).map(plain);
    expect(inRules.length).toBeGreaterThan(20);
    const inModel = [...DATA_MODEL.matchAll(/^\| ([a-z_]+(?:\/\{id\}\/[a-z_]+)?) \|/gm)].map((m) => `${m[1]}/{id}`);
    expect(inModel.length).toBeGreaterThan(40);
    for (const path of new Set([...inRules, ...inModel])) expect(Object.keys(ROWS), path).toContain(path);
    // And the model has every row, so nothing is stored that is not described.
    expect(Object.keys(ROWS).filter((k) => !inModel.includes(k))).toEqual(["traveler_verifications/{id}/private/{id}"]);
  });

  it.each(Object.keys(ROWS))("%s", async (key) => {
    const row = ROWS[key];
    const data = { ...(row.data ?? { x: 1 }) };
    const again = (): Promise<void> => seed((db) => setDoc(doc(db, row.path), data, { merge: true }));
    await again();
    const folder = row.path.split("/").slice(0, -1).join("/");

    expect(await whoMay((who) => getDoc(doc(store(who), row.path))), "get").toEqual(sorted(row.get));
    const list = (who: Who, uid: string, more: QueryConstraint[]): Promise<unknown> =>
      getDocs(query(collection(store(who), folder), ...(row.filter?.(uid) ?? []), ...more));
    // Everyone asks for the person's own rows: those are the ones to protect.
    const asOwner = (who: Who, uid: string): string => (sorted(row.list).includes(who) ? uid : "cust");
    const max = row.max ?? 20;
    expect(await whoMay((who, uid) => list(who, asOwner(who, uid), [limit(max)])), "list").toEqual(sorted(row.list));
    if (row.list && row.max) {
      expect(await whoMay((who, uid) => list(who, asOwner(who, uid), [limit(max + 1)])), "list too long").toEqual([]);
      expect(await whoMay((who, uid) => list(who, asOwner(who, uid), [])), "list without a limit").toEqual([]);
    }

    const change = row.update?.change ?? ((): Record<string, unknown> => ({ x: 2 }));
    expect(await whoMay((who) => updateDoc(doc(store(who), row.path), { ...change(), sneaky: true })), "extra field").toEqual([]);
    expect(await whoMay((who) => updateDoc(doc(store(who), row.path), change())), "update").toEqual(sorted(row.update?.who));
    const target = (who: Who): string => row.create?.path(who) ?? `${folder}/new-${who}`;
    const fresh = (who: Who): Record<string, unknown> =>
      row.create?.data(who) ?? { ...data, uid: who, customerId: who, travelerId: who };
    expect(await whoMay((who) => setDoc(doc(store(who), target(who)), fresh(who))), "create").toEqual(sorted(row.create?.who));
    // The people who may not delete go first: after a delete there is nothing to refuse.
    const mayDelete = sorted(row.delete);
    expect(await whoMay((who) => (mayDelete.includes(who) ? getDoc(doc(store(who), row.path)) : deleteDoc(doc(store(who), row.path)))), "delete")
      .toEqual(mayDelete);
    for (const who of mayDelete) expect(await allowed(deleteDoc(doc(store(who), row.path)))).toBe(true);
  });

  it("a collection nobody thought of is closed", async () => {
    await seed((db) => setDoc(doc(db, "something_new/a"), { uid: "cust" }));
    expect(await whoMay((who) => getDoc(doc(store(who), "something_new/a")))).toEqual([]);
    expect(await whoMay((who) => setDoc(doc(store(who), "something_new/b"), { uid: who }))).toEqual([]);
  });
});

interface FileRow {
  path: string;
  read?: Who[];
  write?: Who[];
  delete?: Who[];
  maxBytes?: number;
}
const UUID = "11111111-2222-4333-8444-555555555555";
const CHAT_FILE = `cust_${UUID}_abcdef123456`;
const FILES: Record<string, FileRow> = {
  "users/{id}/avatar.jpg": { path: "users/cust/avatar.jpg", read: SIGNED_IN },
  "avatar_uploads/{id}/pending.jpg": { path: "avatar_uploads/cust/pending.jpg", read: CUST, write: CUST, delete: CUST, maxBytes: 2 * 1024 * 1024 },
  "chat_uploads/{id}/pending.jpg": { path: "chat_uploads/cust/pending.jpg", read: CUST, write: CUST, delete: CUST, maxBytes: 5 * 1024 * 1024 },
  "request_uploads/{id}/pending.jpg": { path: "request_uploads/cust/pending.jpg", read: CUST, write: CUST, delete: CUST, maxBytes: 5 * 1024 * 1024 },
  "chat_photos/{id}/{id}": { path: `chat_photos/r1/${CHAT_FILE}.jpg`, read: PARTIES },
  "request_photos/{id}": { path: "request_photos/r1.jpg", read: PARTIES },
  // Copies for the admin (Phase 9): only functions read them.
  "evidence/{id}/{id}/{id}": { path: "evidence/reports/r1/p1.jpg" },
};

describe("every storage path x every kind of person", () => {
  const jpeg = { contentType: "image/jpeg" };
  const small = new Uint8Array(64);

  it("the matrix has every path of the rules", () => {
    const inRules = matchPaths(STORAGE_RULES).map(plain);
    expect(inRules.length).toBe(6);
    for (const path of inRules) expect(Object.keys(FILES)).toContain(path);
  });

  it.each(Object.keys(FILES))("%s", async (key) => {
    const row = FILES[key];
    await seed((db) => setDoc(doc(db, "users/cust"), { photoPath: "users/cust/avatar.jpg" }, { merge: true }));
    await seed((db) =>
      setDoc(doc(db, `conversations/r1/messages/cust_${UUID}`), { senderId: "cust", photoPath: `chat_photos/r1/${CHAT_FILE}.jpg` }),
    );
    const again = (): Promise<void> =>
      env.withSecurityRulesDisabled(async (ctx) => {
        await uploadBytes(ref(ctx.storage(), row.path), small, jpeg);
      });
    await again();
    const file = (who: Who): ReturnType<typeof ref> => ref(context(who).storage(), row.path);
    expect(await whoMay((who) => getBytes(file(who))), "read").toEqual(sorted(row.read));
    expect(await whoMay((who) => uploadBytes(file(who), small, { contentType: "text/html" })), "not a picture").toEqual([]);
    for (const who of WHO) {
      expect(await allowed(uploadBytes(file(who), small, jpeg)), `write ${who}`).toBe(sorted(row.write).includes(who));
      if (row.maxBytes && sorted(row.write).includes(who)) {
        expect(await allowed(uploadBytes(file(who), new Uint8Array(row.maxBytes + 1), jpeg)), `too big ${who}`).toBe(false);
      }
      expect(await allowed(deleteObject(file(who))), `delete ${who}`).toBe(sorted(row.delete).includes(who));
      if (sorted(row.delete).includes(who)) await again();
    }
  });

  it("a suspended person and a person without a profile cannot use their own upload slot", async () => {
    for (const who of ["suspended", "admin"] as const) {
      for (const folder of ["avatar_uploads", "chat_uploads", "request_uploads"]) {
        expect(await allowed(uploadBytes(ref(context(who).storage(), `${folder}/${who}/pending.jpg`), small, jpeg)), folder).toBe(false);
      }
    }
  });
});
