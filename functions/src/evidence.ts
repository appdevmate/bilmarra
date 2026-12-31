/**
 * Photo evidence (Phase 9, closes BLM-R-0021). The text of the last chat
 * messages is copied into a report or problem when it is made; the photos
 * (chat, and since Phase 10 the item: BLM-T-0100) are copied here, by a trigger with retry, to a folder no app can read:
 *   evidence/reports/{reportId}/{file}, evidence/disputes/{disputeId}/{file}
 *   evidence/orders/{orderId}/{file}   a delivered order of a deleted
 *                                      account, in case a problem follows
 * Account deletion copies first and stops when a copy fails.
 */
import { DocumentData } from "firebase-admin/firestore";

import { bucket, db } from "./firebase";
import { savePhoto } from "./images";

export type EvidenceKind = "reports" | "disputes" | "orders";

/** Only these are ever copied or shown: never an upload slot. */
const ALLOWED_SOURCE = /^(chat_photos\/[A-Za-z0-9_-]{1,256}\/[A-Za-z0-9_-]{1,256}\.jpg|request_photos\/[A-Za-z0-9_-]{1,256}\.jpg|users\/[A-Za-z0-9_-]{1,128}\/avatar\.jpg)$/;
export const isEvidenceSource = (path: unknown): path is string => typeof path === "string" && ALLOWED_SOURCE.test(path);

export const evidencePath = (kind: EvidenceKind, id: string, source: string): string =>
  `evidence/${kind}/${id}/${source.split("/").pop()}`;

const photosOf = (messages: unknown): string[] =>
  Array.isArray(messages) ? messages.map((m) => (m as DocumentData | null)?.photoPath as unknown).filter(isEvidenceSource) : [];

export async function readPhoto(path: string): Promise<Buffer | null> {
  try {
    return (await bucket().file(path).download())[0];
  } catch (error) {
    if ((error as { code?: unknown }).code === 404) return null;
    throw error;
  }
}

/** Safe to run twice. A photo that is already gone is skipped. */
async function copyAll(kind: EvidenceKind, id: string, sources: string[]): Promise<number> {
  let copied = 0;
  for (const source of new Set(sources)) {
    const target = evidencePath(kind, id, source);
    if ((await bucket().file(target).exists())[0]) continue;
    // An order's saved photos stand in for the deleted originals.
    const photo =
      (await readPhoto(source)) ??
      (kind === "disputes" ? await readPhoto(evidencePath("orders", id.replace(/_\d+$/, ""), source)) : null);
    if (!photo) continue;
    await savePhoto(target, photo);
    copied++;
  }
  return copied;
}

export async function copyReportEvidence(reportId: string): Promise<number> {
  const report = (await db().collection("reports").doc(reportId).get()).data();
  return report ? copyAll("reports", reportId, photosOf(report.evidence)) : 0;
}

export async function copyDisputeEvidence(disputeId: string): Promise<number> {
  const kept = db().collection("disputes").doc(disputeId).collection("private");
  const [first, later] = await Promise.all([kept.doc("evidence").get(), kept.doc("evidence_at_deletion").get()]);
  return copyAll("disputes", disputeId, [...photosOf(first.get("messages")), ...photosOf(later.get("messages"))]);
}

/**
 * Account deletion, before the chat photos go: every photo that an open
 * report, an open problem or a saved copy still needs. Throws on failure.
 */
export async function preserveEvidence(uid: string): Promise<void> {
  const reports = db().collection("reports");
  const [about, by] = await Promise.all([
    reports.where("reportedUid", "==", uid).get(),
    reports.where("reporterId", "==", uid).get(),
  ]);
  for (const id of new Set([...about.docs, ...by.docs].filter((d) => d.get("status") === "open").map((d) => d.id))) {
    await copyReportEvidence(id);
  }
  for (const field of ["customerId", "travelerId"] as const) {
    const disputes = await db().collection("disputes").where(field, "==", uid).get();
    for (const d of disputes.docs) if (d.get("status") === "open") await copyDisputeEvidence(d.id);
    const orders = await db()
      .collection("orders")
      .where(field, "==", uid)
      .where("status", "in", ["delivered", "customer_confirmed"])
      .get();
    for (const order of orders.docs) {
      const saved = await db().collection("order_secrets").doc(order.id).get();
      await copyAll("orders", order.id, photosOf(saved.get("savedEvidence")));
    }
  }
}

/** Job: an order's saved photos go once the order ended (order_secrets is gone). */
export async function runEvidenceCleanup(now: Date = new Date(), minAgeHours = 48): Promise<number> {
  const [files] = await bucket().getFiles({ prefix: "evidence/orders/" });
  let removed = 0;
  for (const file of files) {
    const created = Date.parse(String(file.metadata?.timeCreated ?? ""));
    if (!(now.getTime() - created > minAgeHours * 3600_000)) continue;
    if ((await db().collection("order_secrets").doc(file.name.split("/")[2]).get()).exists) continue;
    await file.delete({ ignoreNotFound: true });
    removed++;
  }
  return removed;
}
