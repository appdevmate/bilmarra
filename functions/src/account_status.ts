/**
 * Suspension state (Phase 9, ADR 0014): account_status/{uid}, server only.
 * It is not on the public profile, so other people cannot read that someone
 * is suspended (closed BLM-R-0030). A missing document means active.
 *
 * A leaf file: every callable that needs an active person asks here. Only
 * admin_actions.ts writes it.
 */
import { DocumentData, DocumentReference, DocumentSnapshot, Transaction } from "firebase-admin/firestore";
import { HttpsError } from "firebase-functions/https";

import { db } from "./firebase";

export const statusRef = (uid: string): DocumentReference => db().collection("account_status").doc(uid);
export const isSuspendedStatus = (status: DocumentSnapshot): boolean => status.get("suspended") === true;

export interface Person {
  uid: string;
  /** The public profile, or undefined when there is none. */
  data: DocumentData | undefined;
  suspended: boolean;
}

/** Reads the profile and the suspension, in the transaction when given. */
export async function readPerson(tx: Transaction | null, uid: string): Promise<Person> {
  const profileRef = db().collection("users").doc(uid);
  const [profile, status] = tx
    ? await Promise.all([tx.get(profileRef), tx.get(statusRef(uid))])
    : await Promise.all([profileRef.get(), statusRef(uid).get()]);
  return { uid, data: profile.data(), suspended: isSuspendedStatus(status) };
}

/** Has an account and is not suspended. */
export const isAvailable = (person: Person): boolean => person.data !== undefined && !person.suspended;

/** The profile, or the error that every callable gives. */
export function requireActive(person: Person): DocumentData {
  if (!person.data) throw new HttpsError("failed-precondition", "profile-required");
  if (person.suspended) throw new HttpsError("permission-denied", "account-suspended");
  return person.data;
}
