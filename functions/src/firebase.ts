import { getApps, initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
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
