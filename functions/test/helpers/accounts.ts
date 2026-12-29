import { FieldValue } from "firebase-admin/firestore";

import { adminAuth, db } from "../../src/firebase";

/** Sets the server-only suspension state, like setSuspension does. */
export async function suspend(uid: string, suspended = true): Promise<void> {
  await db()
    .doc(`account_status/${uid}`)
    .set({ suspended, reason: suspended ? "other" : null, cleanupDone: suspended ? false : null, updatedAt: FieldValue.serverTimestamp() });
}

/** A dashboard account: verified email and the claim in the Auth record. */
export async function makeAdmin(uid: string): Promise<void> {
  const exists = await adminAuth().getUser(uid).catch(() => null);
  if (exists) await adminAuth().updateUser(uid, { emailVerified: true });
  else await adminAuth().createUser({ uid, email: `${uid}@example.com`, emailVerified: true });
  await adminAuth().setCustomUserClaims(uid, { admin: true });
}
