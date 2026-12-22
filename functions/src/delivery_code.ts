/**
 * Delivery code (SPEC 15, owner decision D3). The plain code is returned
 * once to the customer and never stored or logged. Only an HMAC is kept, in
 * order_secrets/{orderId}, which no app can read.
 */
import { createHmac, randomInt, timingSafeEqual } from "node:crypto";

import { defineSecret } from "firebase-functions/params";

import { isEmulator } from "./config";
import { toWesternDigits } from "./validation";

/** Set with `firebase functions:secrets:set` before the first deploy. */
export const ORDER_CODE_SECRET = defineSecret("ORDER_CODE_SECRET");

/** MOCK value, used only on the Firebase emulators. Not a real secret. */
const EMULATOR_SECRET = "emulator-only-order-code-secret";

function secret(): string {
  if (isEmulator() || process.env.FIRESTORE_EMULATOR_HOST) return EMULATOR_SECRET;
  const value = ORDER_CODE_SECRET.value();
  if (!value) throw new Error("ORDER_CODE_SECRET is not set");
  return value;
}

export const newDeliveryCode = (): string => String(randomInt(0, 1_000_000)).padStart(6, "0");

export const hashDeliveryCode = (orderId: string, code: string): string =>
  createHmac("sha256", secret()).update(`${orderId}:${code}`).digest("hex");

export function sameHash(a: string, b: string): boolean {
  const x = Buffer.from(a, "hex");
  const y = Buffer.from(b, "hex");
  return x.length === y.length && x.length > 0 && timingSafeEqual(x, y);
}

/**
 * True when `text` contains the live code (Arabic digits, and any
 * characters between the digits, included). Use it ONLY on the customer's own text: for the
 * traveler, a refusal would tell them that a guess was right.
 */
export function textHasCode(orderId: string, text: string, codeHash: string): boolean {
  const runs = toWesternDigits(text).replace(/[^0-9]/g, "").match(/[0-9]{6,}/g) ?? [];
  for (const run of runs) {
    for (let i = 0; i + 6 <= run.length; i++) {
      if (sameHash(hashDeliveryCode(orderId, run.slice(i, i + 6)), codeHash)) return true;
    }
  }
  return false;
}
