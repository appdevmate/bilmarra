/**
 * What the logs may say about an error: its code or its type. Messages of
 * Firestore, Auth and Storage can hold paths, ids and contacts.
 */
export function errorCode(error: unknown): string {
  const code = typeof error === "object" && error !== null ? (error as { code?: unknown }).code : undefined;
  if (typeof code === "number" || typeof code === "string") return String(code);
  return error instanceof Error ? error.name : "unknown";
}
