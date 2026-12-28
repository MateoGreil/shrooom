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

  test('reads southern and western GPS references', () async {
    final bytes = File('test/fixtures/gps_south_west.jpg').readAsBytesSync();

    final data = await readExifPhotoData(bytes);

    expect(data.latitude, closeTo(-33.8688, 0.0001));
    expect(data.longitude, closeTo(-151.2093, 0.0001));
  });

  test(
    'rejects invalid DMS seconds without dropping the other coordinate',
    () async {
      final bytes = File('test/fixtures/invalid_gps_seconds.jpg')
          .readAsBytesSync();

      final data = await readExifPhotoData(bytes);

      expect(data.latitude, isNull);
      expect(data.longitude, closeTo(2.352219, 0.0001));
    },
  );

  test('accepts zero coordinates when their references are valid', () async {
    final bytes = File('test/fixtures/gps_zero.jpg').readAsBytesSync();

    final data = await readExifPhotoData(bytes);

    expect(data.latitude, 0);
    expect(data.longitude, 0);
  });

  test('returns no coordinates for GPS metadata redacted by Android', () async {
    final bytes = File('test/fixtures/redacted_gps.jpg').readAsBytesSync();

    final data = await readExifPhotoData(bytes);

    expect(data.latitude, isNull);
    expect(data.longitude, isNull);
    expect(data.takenAt, DateTime(2026, 12, 26, 13, 49));
  });

  test('returns no coordinates for a JPEG without GPS', () async {
    final bytes = File('test/fixtures/no_gps.jpg').readAsBytesSync();

    final data = await readExifPhotoData(bytes);

    expect(data.latitude, isNull);
    expect(data.longitude, isNull);
  });
}
