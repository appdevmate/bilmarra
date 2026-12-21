/**
 * Real test pictures (Phase 6, D4): the server decodes every photo, so tests
 * need real JPEGs. `withGps` writes EXIF with a GPS position (Doha), like a
 * phone camera, to prove the server removes it.
 */
import sharp from "sharp";

export async function realJpeg(width = 64, height = 48): Promise<Buffer> {
  return sharp({ create: { width, height, channels: 3, background: { r: 200, g: 120, b: 40 } } })
    .jpeg()
    .toBuffer();
}

export async function jpegWithGps(width = 64, height = 48): Promise<Buffer> {
  return sharp({ create: { width, height, channels: 3, background: { r: 10, g: 120, b: 200 } } })
    .jpeg()
    .withExif({
      IFD0: { Make: "TestPhone", Copyright: "secret-owner" },
      IFD3: { GPSLatitudeRef: "N", GPSLatitude: "25/1 17/1 0/1", GPSLongitudeRef: "E", GPSLongitude: "51/1 31/1 0/1" },
    })
    .toBuffer();
}

/** True when the JPEG still holds EXIF (any metadata block). */
export async function hasExif(jpeg: Buffer): Promise<boolean> {
  const meta = await sharp(jpeg).metadata();
  return meta.exif !== undefined || meta.icc !== undefined || meta.xmp !== undefined;
}
