import { Timestamp } from "firebase-admin/firestore";
import { HttpsError } from "firebase-functions/https";

import { RATE_LIMITS, RateLimitedAction } from "./config";
import { db } from "./firebase";

interface Window {
  count: number;
  startedAt: Timestamp;
}

/**
 * Counts one call of `action` for `uid` and throws `resource-exhausted`
 * when the limit for the current window is reached. Stored in
 * rate_limits/{uid}, which clients can never read or write.
 */
export async function enforceRateLimit(
  uid: string,
  action: RateLimitedAction,
  now: Date = new Date(),
): Promise<void> {
  const { max, windowSeconds } = RATE_LIMITS[action];
  const ref = db().collection("rate_limits").doc(uid);
  await db().runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const current = snap.get(action) as Window | undefined;
    const windowStart = current?.startedAt.toDate();
    const inWindow =
      windowStart !== undefined && now.getTime() - windowStart.getTime() < windowSeconds * 1000;
    if (inWindow && current!.count >= max) {
      throw new HttpsError("resource-exhausted", "rate-limited");
    }
    const next: Window = inWindow
      ? { count: current!.count + 1, startedAt: current!.startedAt }
      : { count: 1, startedAt: Timestamp.fromDate(now) };
    tx.set(ref, { [action]: next, updatedAt: Timestamp.fromDate(now) }, { merge: true });
  });
}
