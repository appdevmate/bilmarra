/**
 * Delivery code (SPEC 15, owner decision D3). The plain code is returned
 * once to the customer and never stored or logged. Only an HMAC is kept, in
 * order_secrets/{orderId}, which no app can read.
 */
import { randomInt, timingSafeEqual } from "node:crypto";

import { keyedHash } from "./secrets";
import { toWesternDigits } from "./validation";

export const newDeliveryCode = (): string => String(randomInt(0, 1_000_000)).padStart(6, "0");

export const hashDeliveryCode = (orderId: string, code: string): string =>
  keyedHash("order", `${orderId}:${code}`);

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
