import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/core/utils/exif_photo.dart';

void main() {
  test('reads GPS coordinates and date from EXIF rationals', () async {
    final bytes = File('test/fixtures/gps_paris.jpg').readAsBytesSync();

    final data = await readExifPhotoData(bytes);

    expect(data.latitude, closeTo(48.856575, 0.0001));
    expect(data.longitude, closeTo(2.352219, 0.0001));
    expect(data.takenAt, DateTime(2026, 10, 14, 9, 41));
  });

  test('returns no coordinates for a JPEG without GPS', () async {
    final bytes = File('test/fixtures/no_gps.jpg').readAsBytesSync();

    final data = await readExifPhotoData(bytes);

    expect(data.latitude, isNull);
    expect(data.longitude, isNull);
  });
}
