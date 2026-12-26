import 'dart:math' as math;

import '../utils/geo_utils.dart';
import 'geometry_ops.dart';
import 'spot_geometry.dart';

class _ProjectedPoint {
  const _ProjectedPoint(this.x, this.y, this.source);

  final double x;
  final double y;
  final GeoPoint source;
}

class _Projection {
  _Projection(List<GeoPoint> points)
    : referenceLatitude =
          points.map((point) => point.latitude).reduce((a, b) => a + b) /
          points.length,
      referenceLongitude = points.first.longitude {
    longitudeScale = metersPerDegreeLongitude(referenceLatitude);
  }

  final double referenceLatitude;
  final double referenceLongitude;
  late final double longitudeScale;

  _ProjectedPoint project(GeoPoint point) {
    var longitudeDelta = point.longitude - referenceLongitude;
    while (longitudeDelta > 180) {
      longitudeDelta -= 360;
    }
    while (longitudeDelta < -180) {
      longitudeDelta += 360;
    }
    return _ProjectedPoint(
      longitudeDelta * longitudeScale,
      (point.latitude - referenceLatitude) * metersPerDegreeLatitude,
      point,
    );
  }

  GeoPoint unproject(double x, double y) => GeoPoint(
    referenceLatitude + y / metersPerDegreeLatitude,
    referenceLongitude + x / longitudeScale,
  );
}

class _CircleCandidate {
  const _CircleCandidate(this.x, this.y, this.radius);

  final double x;
  final double y;
  final double radius;
}

List<GeoPoint> convexHull(List<GeoPoint> points) {
  if (points.length <= 1) return List.of(points);
  final projection = _Projection(points);
  final projected = _uniqueProjectedPoints(points, projection);
  if (projected.length <= 1) {
    return [projected.first.source];
  }
  projected.sort((a, b) {
    final byX = a.x.compareTo(b.x);
    return byX != 0 ? byX : a.y.compareTo(b.y);
  });

  final lower = <_ProjectedPoint>[];
  for (final point in projected) {
    while (lower.length >= 2 &&
        _cross(lower[lower.length - 2], lower.last, point) <= 0.0000001) {
      lower.removeLast();
    }
    lower.add(point);
  }
  final upper = <_ProjectedPoint>[];
  for (final point in projected.reversed) {
    while (upper.length >= 2 &&
        _cross(upper[upper.length - 2], upper.last, point) <= 0.0000001) {
      upper.removeLast();
    }
    upper.add(point);
  }
  lower.removeLast();
  upper.removeLast();
  return [
    for (final point in [...lower, ...upper]) point.source,
  ];
}

SpotCircle? minimumEnclosingCircle(List<GeoPoint> points) {
  if (points.isEmpty) return null;
  final projection = _Projection(points);
  final projected = _uniqueProjectedPoints(points, projection);
  if (projected.length == 1) {
    return SpotCircle(projected.first.source, 0);
  }

  _CircleCandidate? best;
  void consider(double x, double y, double radius) {
    if (radius < 0 || (best != null && radius >= best!.radius)) return;
    final radiusSquared = radius * radius;
    final tolerance = 0.000001 * math.max(1, radiusSquared);
    for (final point in projected) {
      final dx = point.x - x;
      final dy = point.y - y;
      if (dx * dx + dy * dy > radiusSquared + tolerance) return;
    }
    best = _CircleCandidate(x, y, radius);
  }

  final first = projected.first;
  var fallbackRadius = 0.0;
  for (final point in projected.skip(1)) {
    fallbackRadius = math.max(fallbackRadius, _distance(first, point));
  }
  consider(first.x, first.y, fallbackRadius);

  for (var i = 0; i < projected.length; i++) {
    for (var j = i + 1; j < projected.length; j++) {
      final a = projected[i];
      final b = projected[j];
      consider((a.x + b.x) / 2, (a.y + b.y) / 2, _distance(a, b) / 2);
    }
  }

  for (var i = 0; i < projected.length; i++) {
    for (var j = i + 1; j < projected.length; j++) {
      for (var k = j + 1; k < projected.length; k++) {
        final candidate = _circumcircle(
          projected[i],
          projected[j],
          projected[k],
        );
        if (candidate != null) {
          consider(candidate.x, candidate.y, candidate.radius);
        }
      }
    }
  }

  final circle = best!;
  final center = projection.unproject(circle.x, circle.y);
  var radius = 0.0;
  for (final point in points) {
    radius = math.max(
      radius,
      distanceMeters(
        center.latitude,
        center.longitude,
        point.latitude,
        point.longitude,
      ),
    );
  }
  return SpotCircle(center, radius);
}

List<_ProjectedPoint> _uniqueProjectedPoints(
  List<GeoPoint> points,
  _Projection projection,
) {
  final unique = <_ProjectedPoint>[];
  for (final point in points) {
    final projected = projection.project(point);
    if (unique.any((other) => _distance(projected, other) < 0.000001)) {
      continue;
    }
    unique.add(projected);
  }
  return unique;
}

double _cross(_ProjectedPoint origin, _ProjectedPoint a, _ProjectedPoint b) =>
    (a.x - origin.x) * (b.y - origin.y) - (a.y - origin.y) * (b.x - origin.x);

double _distance(_ProjectedPoint a, _ProjectedPoint b) {
  final dx = a.x - b.x;
  final dy = a.y - b.y;
  return math.sqrt(dx * dx + dy * dy);
}

_CircleCandidate? _circumcircle(
  _ProjectedPoint a,
  _ProjectedPoint b,
  _ProjectedPoint c,
) {
  final determinant =
      2 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y));
  if (determinant.abs() < 0.00000001) return null;
  final aSquared = a.x * a.x + a.y * a.y;
  final bSquared = b.x * b.x + b.y * b.y;
  final cSquared = c.x * c.x + c.y * c.y;
  final x =
      (aSquared * (b.y - c.y) +
          bSquared * (c.y - a.y) +
          cSquared * (a.y - b.y)) /
      determinant;
  final y =
      (aSquared * (c.x - b.x) +
          bSquared * (a.x - c.x) +
          cSquared * (b.x - a.x)) /
      determinant;
  final dx = a.x - x;
  final dy = a.y - y;
  return _CircleCandidate(x, y, math.sqrt(dx * dx + dy * dy));
}
