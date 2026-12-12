import 'package:exif/exif.dart';

class ExifPhotoData {
  const ExifPhotoData({this.latitude, this.longitude, this.takenAt});

  final double? latitude;
  final double? longitude;
  final DateTime? takenAt;
}

Future<ExifPhotoData> readExifPhotoData(List<int> bytes) async {
  try {
    final tags = await readExifFromBytes(bytes);
    if (tags.isEmpty) return const ExifPhotoData();
    return ExifPhotoData(
      latitude: _gpsCoordinate(
        tags,
        valueTag: 'GPS GPSLatitude',
        refTag: 'GPS GPSLatitudeRef',
        negativeRefs: const ['S'],
      ),
      longitude: _gpsCoordinate(
        tags,
        valueTag: 'GPS GPSLongitude',
        refTag: 'GPS GPSLongitudeRef',
        negativeRefs: const ['W'],
      ),
      takenAt: _date(
        tags['EXIF DateTimeOriginal']?.printable ??
            tags['Image DateTime']?.printable,
      ),
    );
  } catch (_) {
    return const ExifPhotoData();
  }
}

double? _gpsCoordinate(
  Map<String, IfdTag> tags, {
  required String valueTag,
  required String refTag,
  required List<String> negativeRefs,
}) {
  final values = tags[valueTag]?.values;
  if (values is! IfdRatios || values.ratios.isEmpty) return null;
  if (values.ratios.any((r) => r.denominator == 0)) return null;
  final parts = [for (final r in values.ratios) r.toDouble()];
  var degrees = parts[0];
  if (parts.length > 1) degrees += parts[1] / 60;
  if (parts.length > 2) degrees += parts[2] / 3600;
  final ref = tags[refTag]?.printable.trim().toUpperCase();
  if (ref != null && negativeRefs.any((n) => ref.startsWith(n))) {
    degrees = -degrees;
  }
  return degrees;
}

DateTime? _date(String? printable) {
  if (printable == null || printable.isEmpty) return null;
  final match = RegExp(
    r'(\d{4})[:-](\d{2})[:-](\d{2})[ T](\d{2}):(\d{2}):(\d{2})',
  ).firstMatch(printable);
  if (match == null) return null;
  return DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
    int.parse(match.group(4)!),
    int.parse(match.group(5)!),
    int.parse(match.group(6)!),
  );
}
