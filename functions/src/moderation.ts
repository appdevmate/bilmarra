/**
 * Blocked words (Phase 9, decision D5; SPEC 4 and 21). A small first filter,
 * not a judge: "refuse" words stop the request or trip, "check" words let it
 * through and make a report for the admin. A word list can be bypassed and
 * can hit a harmless item, so the admin can edit it at any time.
 *
 * moderation/words (server only) replaces the lists below once saved. The
 * first lists are a company draft from SPEC 21, not legal advice.
 */
import { createHash } from "node:crypto";

import { DocumentData, FieldValue, Transaction } from "firebase-admin/firestore";
import { HttpsError } from "firebase-functions/https";

import { db } from "./firebase";

export interface WordLists {
  refuse: string[];
  check: string[];
}

export const DEFAULT_WORDS: WordLists = {
  refuse: [
    "drugs", "cocaine", "heroin", "hashish", "cannabis", "marijuana", "captagon", "tramadol", "weed",
    "pistol", "rifle", "ammunition", "explosives", "fireworks", "taser",
    "vodka", "whisky", "whiskey", "wine", "beer",
    "cigarette", "tobacco", "vape", "e-cigarette",
    "counterfeit", "fake passport",
    "مخدرات", "حشيش", "كوكايين", "هيروين", "كبتاجون", "ترامادول", "ماريجوانا",
    "مسدس", "أسلحة", "ذخيرة", "متفجرات", "ألعاب نارية",
    "خمر", "خمور", "بيرة", "نبيذ", "ويسكي", "فودكا",
    "سجائر", "زقاير", "سيجارة", "تبغ", "فيب", "سويكة", "معسل",
    "جواز مزور", "جواز سفر مزور",
  ],
  // Words that are often harmless ("glue gun", "alcohol wipes").
  check: [
    "alcohol", "gun", "weapon", "bullet", "stolen", "replica", "knife", "sword",
    "medicine", "prescription", "antibiotic", "pill", "injection",
    "gold bar", "jewelry", "cash", "passport", "chemical",
    "كحول", "سلاح", "مسروق", "تقليد", "سكين", "سيف", "دخان",
    "دواء", "أدوية", "وصفة طبية", "مضاد حيوي", "إبرة",
    "سبيكة", "مجوهرات", "كاش", "جواز سفر", "كيماويات",
  ],
};

/** Lower case, one form for each Arabic letter, no marks. */
export function normalizeWord(text: string): string {
  return text
    .normalize("NFKC")
    .toLowerCase()
    .replace(/[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640\u200c-\u200f]/g, "")
    .replace(/[أإآٱ]/g, "ا")
    .replace(/ى/g, "ي")
    .replace(/ؤ/g, "و")
    .replace(/ئ/g, "ي")
    .replace(/ة/g, "ه");
}

const tokensOf = (text: string): string[] => normalizeWord(text).split(/[^\p{L}\p{N}]+/u).filter((t) => t.length > 0);

/** The written forms of one token: "والسلاح" is also "السلاح" and "سلاح". */
function forms(token: string): string[] {
  const out = [token];
  const noAnd = /^[وف]/.test(token) && token.length > 3 ? token.slice(1) : token;
  out.push(noAnd);
  if (/^[بك]?ال/.test(noAnd)) out.push(noAnd.replace(/^[بك]?ال/, ""));
  if (noAnd.startsWith("لل")) out.push(noAnd.slice(2));
  if (/^[a-z]{3,}s$/.test(token)) out.push(token.slice(0, -1));
  return out;
}

/** The words of `list` that are in `texts`. Whole words only. */
export function findWords(texts: readonly (string | null | undefined)[], list: readonly string[]): string[] {
  const lines = texts.filter((t): t is string => typeof t === "string").map((t) => tokensOf(t).map(forms));
  return list.filter((word) => {
    const parts = tokensOf(word);
    if (parts.length === 0) return false;
    return lines.some((line) =>
      line.some((_, i) => i + parts.length <= line.length && parts.every((p, k) => line[i + k].includes(p))),
    );
  });
}

export const wordsRef = (): FirebaseFirestore.DocumentReference => db().collection("moderation").doc("words");

export async function currentWords(tx: Transaction | null = null): Promise<WordLists> {
  const saved = (await (tx ? tx.get(wordsRef()) : wordsRef().get())).data();
  const list = (v: unknown, fallback: string[]): string[] => (Array.isArray(v) ? v.filter((w) => typeof w === "string") : fallback);
  return { refuse: list(saved?.refuse, DEFAULT_WORDS.refuse), check: list(saved?.check, DEFAULT_WORDS.check) };
}

/** A name or bio with a refused word (Phase 10). "Check" words are fine there. */
export async function refuseWords(texts: readonly (string | null)[]): Promise<void> {
  if (findWords(texts, (await currentWords()).refuse).length > 0) {
    throw new HttpsError("invalid-argument", "text-not-allowed");
  }
}

/** Throws for a refused word; returns the words an admin should look at. */
export async function checkWords(texts: readonly (string | null | undefined)[]): Promise<string[]> {
  if (!texts.some((t) => typeof t === "string" && t.length > 0)) return [];
  const words = await currentWords();
  if (findWords(texts, words.refuse).length > 0) throw new HttpsError("invalid-argument", "item-not-allowed");
  return findWords(texts, words.check);
}

/** A report made by the system, in the transaction of the request or trip. */
export function systemReport(
  tx: Transaction,
  input: { targetType: "request" | "trip"; targetId: string; reportedUid: string; texts: (string | null)[]; words: string[]; photoPath?: string | null },
): void {
  const data: DocumentData = {
    reporterId: null,
    source: "system",
    targetType: input.targetType,
    targetId: input.targetId,
    reportedUid: input.reportedUid,
    reason: "prohibited_item",
    note: null,
    words: input.words,
    evidence: [
      ...input.texts.filter((t) => t !== null).map((text) => ({ text })),
      ...(input.photoPath ? [{ kind: "item", photoPath: input.photoPath }] : []),
    ],
    status: "open",
    createdAt: FieldValue.serverTimestamp(),
  };
  // One report per text: an edit never replaces what was found before. The
  // same text again opens the same report again.
  const version = createHash("sha256").update(JSON.stringify(data.evidence)).digest("hex").slice(0, 10);
  tx.set(db().collection("reports").doc(`system_${input.targetType}_${input.targetId}_${version}`), data);
}
