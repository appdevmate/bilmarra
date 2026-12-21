/**
 * Photo uploads (Phase 6, owner decision D4; risks BLM-R-0008, BLM-R-0020).
 *
 * The app uploads a photo to a one-file slot that only its owner can write
 * (`{kind}_uploads/{uid}/pending.jpg`). A callable then checks the slot
 * (type, size, age), decodes the picture and re-encodes it as a new JPEG.
 * Re-encoding drops every piece of metadata (EXIF, GPS location, comments)
 * and anything that is not a picture, whatever app made the upload. Only
 * the re-encoded copy is stored where other people can read it, without a
 * download token, so the Storage rules decide who may open it.
 *
 * sharp (libvips) does the work: see docs/adr/0009 for the version and why.
 */
import { HttpsError } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";
import sharp from "sharp";

import { IMAGE_LIMITS } from "./config";
import { bucket } from "./firebase";

const HOUR_MS = 60 * 60 * 1000;

export type UploadKind = "request" | "chat" | "avatar";

/** The one upload slot of a user for a kind of photo. */
export const uploadSlot = (kind: UploadKind, uid: string): string => `${kind}_uploads/${uid}/pending.jpg`;

/** Prefixes of every upload slot folder (cleared by the scheduled job). */
export const UPLOAD_PREFIXES = ["request_uploads/", "chat_uploads/", "avatar_uploads/"] as const;

export interface PreparedPhoto {
  /** The slot path and the version that was checked (deleted after use). */
  slot: string;
  generation: number | null;
  /** The re-encoded JPEG, without metadata. */
  jpeg: Buffer;
}

interface SlotRules {
  maxBytes: number;
  maxAgeHours: number;
  maxSide: number;
}

function invalidPhoto(): HttpsError {
  return new HttpsError("invalid-argument", "invalid-photo");
}

/**
 * Decodes `input` and writes a new JPEG: turned upright from the EXIF
 * orientation, at most `maxSide` pixels on its longest side, no metadata.
 * Refuses anything that is not a picture, a broken picture, and pictures
 * larger than IMAGE_LIMITS.maxInputPixels (decompression bombs).
 */
export async function reencodeJpeg(input: Buffer, maxSide: number = IMAGE_LIMITS.maxSide): Promise<Buffer> {
  try {
    const image = sharp(input, {
      limitInputPixels: IMAGE_LIMITS.maxInputPixels,
      failOn: "error",
      animated: false,
    });
    const meta = await image.metadata();
    if (!meta.format || !["jpeg", "png", "webp", "heif"].includes(meta.format)) throw new Error("format");
    // sharp never copies metadata unless asked (no keepMetadata/withMetadata).
    return await image
      .rotate()
      .resize({ width: maxSide, height: maxSide, fit: "inside", withoutEnlargement: true })
      .jpeg({ quality: IMAGE_LIMITS.jpegQuality, mozjpeg: false })
      .toBuffer();
  } catch {
    throw invalidPhoto();
  }
}

/**
 * Checks the caller's slot (type, size, age), downloads exactly that
 * version and re-encodes it. Throws `photo-missing` or `invalid-photo`.
 */
export async function preparePhoto(
  kind: UploadKind,
  uid: string,
  rules: SlotRules,
  now: Date,
): Promise<PreparedPhoto> {
  const slot = uploadSlot(kind, uid);
  const file = bucket().file(slot);
  let metadata: Record<string, unknown>;
  try {
    [metadata] = (await file.getMetadata()) as unknown as [Record<string, unknown>];
  } catch {
    throw new HttpsError("failed-precondition", "photo-missing");
  }
  const size = Number(metadata.size ?? Number.NaN);
  const createdRaw = metadata.timeCreated ?? metadata.updated;
  const created = typeof createdRaw === "string" ? Date.parse(createdRaw) : Number.NaN;
  const fresh = Number.isFinite(created) && now.getTime() - created <= rules.maxAgeHours * HOUR_MS;
  if (metadata.contentType !== "image/jpeg" || !Number.isFinite(size) || size <= 0 || size > rules.maxBytes || !fresh) {
    throw invalidPhoto();
  }
  const genRaw = Number(metadata.generation ?? Number.NaN);
  const generation = Number.isFinite(genRaw) ? genRaw : null;
  let raw: Buffer;
  try {
    [raw] = await (generation !== null ? bucket().file(slot, { generation }) : file).download();
  } catch {
    throw new HttpsError("failed-precondition", "photo-missing");
  }
  if (raw.length > rules.maxBytes) throw invalidPhoto();
  return { slot, generation, jpeg: await reencodeJpeg(raw, rules.maxSide) };
}

/**
 * Stores a re-encoded photo. No download token is written: a link made for
 * the slot can never open it, and the Storage rules decide who may read it.
 */
export async function savePhoto(path: string, jpeg: Buffer): Promise<void> {
  await bucket()
    .file(path)
    .save(jpeg, {
      resumable: false,
      contentType: "image/jpeg",
      metadata: { metadata: { reencoded: "true" } },
    });
}

/** The error code only: Storage messages can hold paths (ids, uids). */
function errorCode(error: unknown): string {
  const code = typeof error === "object" && error !== null ? (error as { code?: unknown }).code : undefined;
  return typeof code === "number" || typeof code === "string" ? String(code) : "unknown";
}

/** Removes the checked slot version only (a newer upload stays). */
export async function clearSlot(photo: PreparedPhoto): Promise<void> {
  const match = photo.generation !== null ? { ifGenerationMatch: photo.generation } : {};
  await bucket()
    .file(photo.slot)
    .delete({ ignoreNotFound: true, ...match })
    .catch(() => undefined);
}

/** Best-effort removal of a stored photo (unused copy, deleted account). */
export async function deletePhoto(path: string): Promise<void> {
  await bucket()
    .file(path)
    .delete({ ignoreNotFound: true })
    .catch((error: unknown) => logger.warn("photo delete failed", { code: errorCode(error) }));
}
