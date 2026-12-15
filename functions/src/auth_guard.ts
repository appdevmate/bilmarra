import { CallableRequest, HttpsError } from "firebase-functions/https";

/** Returns the caller's uid or throws `unauthenticated`. */
export function requireUid(request: Pick<CallableRequest<unknown>, "auth">): string {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "sign-in-required");
  return uid;
}
