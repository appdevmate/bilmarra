import { getApps, initializeApp } from "firebase-admin/app";
import { getAuth, type UserRecord } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";

/**
 * Lazily initialised Admin SDK. In Cloud Functions, FIREBASE_CONFIG gives
 * the project and bucket. In emulator tests only GCLOUD_PROJECT is set, so
 * the default bucket name is derived from it.
 */
function app(): ReturnType<typeof initializeApp> {
  const existing = getApps()[0];
  if (existing) return existing;
  if (process.env.FIREBASE_CONFIG) return initializeApp();
  const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
  return initializeApp({ projectId, storageBucket: `${projectId}.appspot.com` });
}

export const db = (): ReturnType<typeof getFirestore> => getFirestore(app());
export const adminAuth = (): ReturnType<typeof getAuth> => getAuth(app());
export const bucket = (): ReturnType<ReturnType<typeof getStorage>["bucket"]> =>
  getStorage(app()).bucket();

/**
 * The sign-in account, or null when there is none. Every other error is
 * thrown: "Firebase did not answer" must never look like "no such person".
 */
export async function authUser(uid: string): Promise<UserRecord | null> {
  try {
    return await adminAuth().getUser(uid);
  } catch (error) {
    if ((error as { code?: unknown }).code === "auth/user-not-found") return null;
    throw error;
  }
}
