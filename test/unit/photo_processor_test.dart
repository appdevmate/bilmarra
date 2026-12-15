import 'dart:typed_data';

import 'package:bilmarra/features/profile/data/photo_processor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  Uint8List jpegWithGps({int width = 1600, int height = 1200}) {
    final img.Image image = img.Image(width: width, height: height);
    img.fill(image, color: img.ColorRgb8(22, 160, 133));
    image.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(25, 1);
    image.exif.gpsIfd['GPSLongitude'] = img.IfdValueRational(51, 1);
    image.exif.imageIfd['Make'] = img.IfdValueAscii('TestPhone');
    return img.encodeJpg(image);
  }

  test('the test photo really carries GPS data', () {
    final img.Image? decoded = img.decodeJpg(jpegWithGps());
    expect(decoded!.exif.gpsIfd.isEmpty, isFalse);
  });

  test('removes all EXIF data, including GPS location', () {
    final Uint8List out = PhotoProcessor.prepareAvatarSync(jpegWithGps())!;
    final img.Image decoded = img.decodeJpg(out)!;
    expect(decoded.exif.gpsIfd.isEmpty, isTrue);
    expect(decoded.exif.imageIfd.isEmpty, isTrue);
  });

  test('resizes to at most 512 px and stays under 2 MB', () {
    final Uint8List out = PhotoProcessor.prepareAvatarSync(
      jpegWithGps(width: 900, height: 3000),
    )!;
    final img.Image decoded = img.decodeJpg(out)!;
    expect(decoded.height, PhotoProcessor.maxSide);
    expect(decoded.width, lessThan(PhotoProcessor.maxSide));
    expect(out.lengthInBytes, lessThan(PhotoProcessor.maxBytes));
  });

  test('returns null for data that is not an image', () {
    expect(
      PhotoProcessor.prepareAvatarSync(Uint8List.fromList(<int>[1, 2, 3, 4])),
      isNull,
    );
  });
}
