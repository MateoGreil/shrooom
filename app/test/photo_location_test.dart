import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/core/geometry/photo_location.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/core/utils/geo_utils.dart';

void main() {
  test('convexHull keeps only exterior vertices', () {
    const southWest = GeoPoint(48.0, 2.0);
    const southEast = GeoPoint(48.0, 2.01);
    const northEast = GeoPoint(48.01, 2.01);
    const northWest = GeoPoint(48.01, 2.0);
    final hull = convexHull([
      const GeoPoint(48.005, 2.005),
      northEast,
      const GeoPoint(48.0, 2.005),
      southWest,
      const GeoPoint(48.005, 2.01),
      northWest,
      southEast,
      const GeoPoint(48.005, 2.005),
    ]);

    expect(hull, hasLength(4));
    expect(hull, containsAll([southWest, southEast, northEast, northWest]));
    expect(hull, isNot(contains(const GeoPoint(48.005, 2.005))));
  });

  test('convexHull reduces collinear points to their endpoints', () {
    final hull = convexHull([
      const GeoPoint(48.0, 2.0),
      const GeoPoint(48.001, 2.001),
      const GeoPoint(48.002, 2.002),
      const GeoPoint(48.003, 2.003),
    ]);

    expect(hull, hasLength(2));
    expect(hull.first, const GeoPoint(48.0, 2.0));
    expect(hull.last, const GeoPoint(48.003, 2.003));
  });

  test('minimumEnclosingCircle uses the diameter for two points', () {
    const a = GeoPoint(48.0, 2.0);
    const b = GeoPoint(48.0, 2.002);
    final circle = minimumEnclosingCircle([a, b])!;

    expect(circle.center.latitude, closeTo(48.0, 0.0000001));
    expect(circle.center.longitude, closeTo(2.001, 0.0000001));
    expect(circle.radiusMeters, closeTo(74.0, 1.0));
    expect(_contains(circle, a), isTrue);
    expect(_contains(circle, b), isTrue);
  });

  test('minimumEnclosingCircle contains every point with minimal radius', () {
    const a = GeoPoint(48.0, 2.0);
    const b = GeoPoint(48.0, 2.01);
    const c = GeoPoint(48.01, 2.0);
    const interior = GeoPoint(48.002, 2.002);
    final circle = minimumEnclosingCircle([a, interior, c, b])!;

    expect(circle.center.latitude, closeTo(48.005, 0.000001));
    expect(circle.center.longitude, closeTo(2.005, 0.000001));
    expect(circle.radiusMeters, closeTo(669.0, 2.0));
    for (final point in [a, b, c, interior]) {
      expect(_contains(circle, point), isTrue);
    }
  });

  test('minimumEnclosingCircle handles one point and empty input', () {
    const point = GeoPoint(48.0, 2.0);
    final circle = minimumEnclosingCircle([point])!;
    expect(circle.center, point);
    expect(circle.radiusMeters, 0);
    expect(minimumEnclosingCircle([]), isNull);
  });
}

bool _contains(SpotCircle circle, GeoPoint point) =>
    distanceMeters(
      circle.center.latitude,
      circle.center.longitude,
      point.latitude,
      point.longitude,
    ) <=
    circle.radiusMeters + 0.001;
