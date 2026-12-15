import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Turns a picked photo into a small JPEG for the profile.
///
/// Re-encoding drops all EXIF metadata, including GPS location, so a photo
/// never reveals where it was taken (Phase 2 security review). The image is
/// rotated upright first, then resized to at most [maxSide] pixels.
abstract final class PhotoProcessor {
  static const int maxSide = 512;
  static const int maxBytes = 2 * 1024 * 1024;

  /// Runs off the UI thread. Returns null if the bytes are not an image.
  static Future<Uint8List?> prepareAvatar(Uint8List raw) =>
      compute(prepareAvatarSync, raw);

  @visibleForTesting
  static Uint8List? prepareAvatarSync(Uint8List raw) {
    final img.Image? decoded = img.decodeImage(raw);
    if (decoded == null) return null;
    img.Image image = img.bakeOrientation(decoded);
    if (image.width > maxSide || image.height > maxSide) {
      image = image.width >= image.height
          ? img.copyResize(image, width: maxSide)
          : img.copyResize(image, height: maxSide);
    }
    image.exif = img.ExifData();
    final Uint8List jpeg = img.encodeJpg(image, quality: 85);
    return jpeg.lengthInBytes <= maxBytes ? jpeg : null;
  }
}
