/** 8 letters and digits, without 0/O, 1/I/L (see invites.ts). */
const CODE = /^[A-HJKMNP-Z2-9]{8}$/;

/** Spaces, dashes and small letters are fine. Null when it cannot be a code. */
export function cleanInviteCode(value: unknown): string | null {
  if (typeof value !== "string" || value.length > 40) return null;
  const code = value.replace(/[\s-]/g, "").toUpperCase();
  return CODE.test(code) ? code : null;
}
