/**
 * Function secrets and the keyed hashes made with them. Values are never in
 * git or in logs. Before the first deploy (owner step):
 *   firebase functions:secrets:set ORDER_CODE_SECRET
 *   firebase functions:secrets:set ID_HASH_SECRET
 */
import { createHmac } from "node:crypto";

import { defineSecret } from "firebase-functions/params";

import { isEmulator } from "./config";

export const ORDER_CODE_SECRET = defineSecret("ORDER_CODE_SECRET");
export const ID_HASH_SECRET = defineSecret("ID_HASH_SECRET");

const SECRETS = { order: ORDER_CODE_SECRET, id: ID_HASH_SECRET } as const;

/** MOCK values, used only on the Firebase emulators. Not real secrets. */
const EMULATOR_VALUES: Record<keyof typeof SECRETS, string> = {
  order: "emulator-only-order-code-secret",
  id: "emulator-only-id-hash-secret",
};

/** HMAC-SHA256 as hex. Without the secret nobody can guess and compare. */
export function keyedHash(secret: keyof typeof SECRETS, text: string): string {
  const onEmulator = isEmulator() || Boolean(process.env.FIRESTORE_EMULATOR_HOST);
  const key = onEmulator ? EMULATOR_VALUES[secret] : SECRETS[secret].value();
  if (!key) throw new Error(`secret ${secret} is not set`);
  return createHmac("sha256", key).update(text).digest("hex");
}
