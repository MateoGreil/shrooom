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
        positiveRefs: const ['N'],
        negativeRefs: const ['S'],
        maxAbsoluteValue: 90,
      ),
      longitude: _gpsCoordinate(
        tags,
        valueTag: 'GPS GPSLongitude',
        refTag: 'GPS GPSLongitudeRef',
        positiveRefs: const ['E'],
        negativeRefs: const ['W'],
        maxAbsoluteValue: 180,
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
  required List<String> positiveRefs,
  required List<String> negativeRefs,
  required double maxAbsoluteValue,
}) {
  final values = tags[valueTag]?.values;
  final List<double> parts;
  if (values is IfdRatios) {
    if (values.ratios.isEmpty ||
        values.ratios.any((ratio) => ratio.denominator == 0)) {
      return null;
    }
    parts = [for (final ratio in values.ratios) ratio.toDouble()];
  } else if (values is IfdInts) {
    if (values.ints.isEmpty) return null;
    parts = [for (final value in values.ints) value.toDouble()];
  } else {
    return null;
  }
  if (parts.any((part) => !part.isFinite || part < 0)) return null;
  if (parts.length > 1 && parts[1] >= 60) return null;
  if (parts.length > 2 && parts[2] >= 60) return null;

  final ref = tags[refTag]?.printable.trim().toUpperCase();
  if (ref == null || ref.isEmpty) return null;
  final negative = negativeRefs.any((candidate) => ref.startsWith(candidate));
  if (!negative &&
      !positiveRefs.any((candidate) => ref.startsWith(candidate))) {
    return null;
  }

  var degrees = parts[0];
  if (parts.length > 1) degrees += parts[1] / 60;
  if (parts.length > 2) degrees += parts[2] / 3600;
  if (degrees > maxAbsoluteValue) return null;
  return negative ? -degrees : degrees;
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
