/**
 * Who may use the dashboard, and the admin log (Phase 9, ADR 0013).
 *
 * Every admin callable starts with requireAdmin and writes one entry in
 * admin_audit_logs in the same transaction as its change (adminLog). A look
 * at private data is written first (adminLook): when that fails, nothing is
 * returned.
 */
import { FieldValue, Transaction } from "firebase-admin/firestore";
import { CallableRequest, HttpsError } from "firebase-functions/https";

import { requireUid } from "./auth_guard";
import { ADMIN_LIMITS } from "./config";
import { adminAuth, db } from "./firebase";

const adminOnly = (): HttpsError => new HttpsError("permission-denied", "admin-only");

/**
 * The claim in the token, then the live Auth record: a removed admin is
 * stopped at once, not when the token ends (up to 1 hour).
 */
export async function requireAdmin(
  request: Pick<CallableRequest<unknown>, "auth">,
  nowMs: number = Date.now(),
): Promise<string> {
  const uid = requireUid(request);
  const token = request.auth!.token;
  if (token.admin !== true) throw adminOnly();
  const user = await adminAuth()
    .getUser(uid)
    .catch(() => null);
  if (!user || user.disabled || user.customClaims?.admin !== true) throw adminOnly();
  if (!user.emailVerified) throw new HttpsError("permission-denied", "email-not-verified");
  const signedInAt = Number(token.auth_time ?? 0) * 1000;
  // tokensValidAfterTime has whole seconds, like auth_time.
  const validAfter = user.tokensValidAfterTime ? Date.parse(user.tokensValidAfterTime) : 0;
  if (signedInAt < validAfter || nowMs - signedInAt > ADMIN_LIMITS.sessionHours * 3600_000) {
    throw new HttpsError("unauthenticated", "sign-in-again");
  }
  return uid;
}

/**
 * An admin never decides about, or looks into, their own things. Their own
 * app accounts are in admin_accounts/{uid} (written by make_admin.mjs).
 */
export async function refuseOwn(tx: Transaction | null, adminUid: string, people: unknown[]): Promise<void> {
  const ids = [...new Set(people.filter((p): p is string => typeof p === "string" && p.length > 0))];
  if (ids.length === 0) return;
  const refs = ids.map((id) => db().collection("admin_accounts").doc(id));
  const own = tx ? await tx.getAll(...refs) : await db().getAll(...refs);
  if (ids.includes(adminUid) || own.some((d) => d.get("adminUid") === adminUid)) {
    throw new HttpsError("permission-denied", "own-content");
  }
}

export interface AdminEntry {
  adminUid: string;
  action: string;
  /** A document path, never a contact or a text. */
  target: string;
  /** The person it is about, for the history on their page. */
  targetUid?: string | null;
  /** When it is about more than one person (both people of an order). */
  targetUids?: string[];
  /** Never shown: people whose own dashboard must hide this row (a reporter). */
  hiddenFor?: string[];
  before?: string | null;
  after?: string | null;
  reason?: string | null;
  note?: string | null;
}

const entryData = (e: AdminEntry): FirebaseFirestore.DocumentData => ({
  adminUid: e.adminUid,
  action: e.action,
  target: e.target,
  targetUid: e.targetUid ?? null,
  // The history of a person is found with this list.
  targetUids: e.targetUids ?? (e.targetUid ? [e.targetUid] : []),
  ...(e.hiddenFor && e.hiddenFor.length > 0 ? { hiddenFor: e.hiddenFor } : {}),
  before: e.before ?? null,
  after: e.after ?? null,
  reason: e.reason ?? null,
  note: e.note ?? null,
  // The clean-up job finds old notes with this (retention.ts).
  hasNote: (e.note ?? null) !== null,
  at: FieldValue.serverTimestamp(),
});

/** The entry of a change, in its transaction. */
export function adminLog(tx: Transaction, entry: AdminEntry): void {
  tx.create(db().collection("admin_audit_logs").doc(), entryData(entry));
}

/** For AdminEntry.targetUids: the ids in a list that can have gaps. */
export const everybody = (people: unknown[]): string[] =>
  people.filter((p): p is string => typeof p === "string" && p.length > 0);

/** The entry of a look at private data. Await it before reading. */
export async function adminLook(entry: AdminEntry): Promise<void> {
  await db().collection("admin_audit_logs").add(entryData(entry));
}

// ------------------------------------------------------------------ input

export const invalid = (field: string): HttpsError => new HttpsError("invalid-argument", `invalid-${field}`);
const ID_PATTERN = /^[A-Za-z0-9_-]{1,256}$/;

export function adminInput(data: unknown, keys: readonly string[]): Record<string, unknown> {
  if (typeof data !== "object" || data === null || Array.isArray(data)) throw invalid("input");
  for (const key of Object.keys(data)) if (!keys.includes(key)) throw invalid(key);
  return data as Record<string, unknown>;
}

export function requireId(value: unknown, field: string): string {
  if (typeof value !== "string" || !ID_PATTERN.test(value)) throw invalid(field);
  return value;
}

export function requireOneOf<T extends string>(value: unknown, allowed: readonly T[], field: string): T {
  if (typeof value !== "string" || !(allowed as readonly string[]).includes(value)) throw invalid(field);
  return value as T;
}

/** For admins only, kept in the log. */
export function optionalNote(value: unknown): string | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== "string") throw invalid("note");
  const text = value.trim();
  if (text.length > ADMIN_LIMITS.noteMax) throw invalid("note");
  return text.length === 0 ? null : text;
}

export function requireNote(value: unknown): string {
  const note = optionalNote(value);
  if (note === null || note.length < ADMIN_LIMITS.noteMin) throw invalid("note");
  return note;
}
