import 'dart:math' as math;

import '../utils/geo_utils.dart';
import 'spot_geometry.dart';

bool geometryContains(SpotGeometry geometry, GeoPoint p) {
  switch (geometry) {
    case SpotPoint(:final center):
      return distanceMeters(
            center.latitude,
            center.longitude,
            p.latitude,
            p.longitude,
          ) <=
          pointContainmentMeters;
    case SpotCircle(:final center, :final radiusMeters):
      return distanceMeters(
            center.latitude,
            center.longitude,
            p.latitude,
            p.longitude,
          ) <=
          radiusMeters;
    case SpotArea(:final points):
      return pointInPolygon(p, points);
  }
}

bool geometriesOverlap(SpotGeometry a, SpotGeometry b) {
  return _overlap(a, b) || _overlap(b, a);
}

bool _overlap(SpotGeometry a, SpotGeometry b) {
  switch (a) {
    case SpotPoint(:final center):
      return geometryContains(b, center);
    case SpotCircle(:final center, :final radiusMeters):
      switch (b) {
        case SpotPoint(center: final bc):
          return distanceMeters(
                center.latitude,
                center.longitude,
                bc.latitude,
                bc.longitude,
              ) <=
              radiusMeters;
        case SpotCircle(center: final bc, radiusMeters: final br):
          return distanceMeters(
                center.latitude,
                center.longitude,
                bc.latitude,
                bc.longitude,
              ) <=
              radiusMeters + br;
        case SpotArea(points: final pts):
          return circleIntersectsPolygon(center, radiusMeters, pts);
      }
    case SpotArea(:final points):
      switch (b) {
        case SpotPoint(center: final bc):
          return pointInPolygon(bc, points);
        case SpotCircle(center: final bc, radiusMeters: final br):
          return circleIntersectsPolygon(bc, br, points);
        case SpotArea(points: final other):
          return polygonsOverlap(points, other);
      }
  }
}

bool geometryCovers(SpotGeometry cover, SpotGeometry covered) {
  switch (covered) {
    case SpotPoint(:final center):
      return geometryContains(cover, center);
    case SpotCircle(:final center, :final radiusMeters):
      switch (cover) {
        case SpotCircle(center: final cc, radiusMeters: final cr):
          return distanceMeters(
                    center.latitude,
                    center.longitude,
                    cc.latitude,
                    cc.longitude,
                  ) +
                  radiusMeters <=
              cr;
        case SpotArea(points: final pts):
          return pointInPolygon(center, pts) &&
              _circleInsidePolygon(center, radiusMeters, pts);
        case SpotPoint():
          return false;
      }
    case SpotArea(:final points):
      switch (cover) {
        case SpotArea(points: final outer):
          return points.every((v) => pointInPolygon(v, outer)) &&
              !polygonsEdgesCross(points, outer);
        case SpotCircle():
        case SpotPoint():
          return false;
      }
  }
}

bool _circleInsidePolygon(
  GeoPoint center,
  double radius,
  List<GeoPoint> polygon,
) {
  for (var i = 0; i < polygon.length; i++) {
    final a = polygon[i];
    final b = polygon[(i + 1) % polygon.length];
    if (distancePointToSegment(center, a, b) < radius) return false;
  }
  return true;
}

bool pointInPolygon(GeoPoint p, List<GeoPoint> polygon) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final pi = polygon[i];
    final pj = polygon[j];
    final crosses =
        (pi.longitude > p.longitude) != (pj.longitude > p.longitude);
    if (crosses) {
      final latAtLng =
          (pj.latitude - pi.latitude) *
              (p.longitude - pi.longitude) /
              (pj.longitude - pi.longitude) +
          pi.latitude;
      if (p.latitude < latAtLng) inside = !inside;
    }
  }
  return inside;
}

bool circleIntersectsPolygon(
  GeoPoint center,
  double radius,
  List<GeoPoint> polygon,
) {
  if (pointInPolygon(center, polygon)) return true;
  for (var i = 0; i < polygon.length; i++) {
    final a = polygon[i];
    final b = polygon[(i + 1) % polygon.length];
    if (distancePointToSegment(center, a, b) <= radius) return true;
  }
  return false;
}

bool polygonsOverlap(List<GeoPoint> a, List<GeoPoint> b) {
  if (a.any((v) => pointInPolygon(v, b))) return true;
  if (b.any((v) => pointInPolygon(v, a))) return true;
  for (var i = 0; i < a.length; i++) {
    final a1 = a[i];
    final a2 = a[(i + 1) % a.length];
    for (var j = 0; j < b.length; j++) {
      final b1 = b[j];
      final b2 = b[(j + 1) % b.length];
      if (segmentsIntersect(a1, a2, b1, b2)) return true;
    }
  }
  return false;
}

bool segmentsIntersect(GeoPoint a1, GeoPoint a2, GeoPoint b1, GeoPoint b2) {
  double cross(GeoPoint o, GeoPoint a, GeoPoint b) =>
      (a.longitude - o.longitude) * (b.latitude - o.latitude) -
      (a.latitude - o.latitude) * (b.longitude - o.longitude);

  final d1 = cross(b1, b2, a1);
  final d2 = cross(b1, b2, a2);
  final d3 = cross(a1, a2, b1);
  final d4 = cross(a1, a2, b2);

  return ((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
      ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0));
}

double distancePointToSegment(GeoPoint p, GeoPoint a, GeoPoint b) {
  final latRad = p.latitude * math.pi / 180;
  final xScale = 111320 * math.cos(latRad);
  const yScale = 110540.0;

  final px = p.longitude * xScale;
  final py = p.latitude * yScale;
  final ax = a.longitude * xScale;
  final ay = a.latitude * yScale;
  final bx = b.longitude * xScale;
  final by = b.latitude * yScale;

  final dx = bx - ax;
  final dy = by - ay;
  final lengthSq = dx * dx + dy * dy;
  if (lengthSq == 0) {
    return math.sqrt((px - ax) * (px - ax) + (py - ay) * (py - ay));
  }
  var t = ((px - ax) * dx + (py - ay) * dy) / lengthSq;
  t = t < 0 ? 0 : (t > 1 ? 1 : t);
  final cx = ax + t * dx;
  final cy = ay + t * dy;
  return math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy));
}

GeoPoint centroidOf(List<GeoPoint> points) {
  var lat = 0.0;
  var lng = 0.0;
  for (final p in points) {
    lat += p.latitude;
    lng += p.longitude;
  }
  return GeoPoint(lat / points.length, lng / points.length);
}

GeoPoint? geometryCenter(SpotGeometry? geometry) {
  if (geometry == null) return null;
  return switch (geometry) {
    SpotPoint(:final center) || SpotCircle(:final center) => center,
    SpotArea(:final points) => centroidOf(points),
  };
}

const metersPerDegreeLatitude = 111320;

double metersPerDegreeLongitude(double latitude) =>
    metersPerDegreeLatitude * math.cos(latitude * math.pi / 180);

List<GeoPoint> geometryOutline(SpotGeometry geometry) => switch (geometry) {
  SpotPoint(:final center) => [center],
  SpotCircle(:final center, :final radiusMeters) => [
    GeoPoint(
      center.latitude + radiusMeters / metersPerDegreeLatitude,
      center.longitude,
    ),
    GeoPoint(
      center.latitude - radiusMeters / metersPerDegreeLatitude,
      center.longitude,
    ),
    GeoPoint(
      center.latitude,
      center.longitude +
          radiusMeters / metersPerDegreeLongitude(center.latitude),
    ),
    GeoPoint(
      center.latitude,
      center.longitude -
          radiusMeters / metersPerDegreeLongitude(center.latitude),
    ),
  ],
  SpotArea(:final points) => points,
};

GeoPoint boundingBoxCenter(List<SpotGeometry> geometries) {
  var minLat = double.infinity;
  var maxLat = double.negativeInfinity;
  var minLng = double.infinity;
  var maxLng = double.negativeInfinity;
  void extend(double lat, double lng, double radiusMeters) {
    minLat = math.min(minLat, lat - radiusMeters / metersPerDegreeLatitude);
    maxLat = math.max(maxLat, lat + radiusMeters / metersPerDegreeLatitude);
    final longitudeSpan = radiusMeters / metersPerDegreeLongitude(lat);
    minLng = math.min(minLng, lng - longitudeSpan);
    maxLng = math.max(maxLng, lng + longitudeSpan);
  }

  for (final geometry in geometries) {
    for (final point in geometryOutline(geometry)) {
      extend(point.latitude, point.longitude, 0);
    }
  }
  return GeoPoint((minLat + maxLat) / 2, (minLng + maxLng) / 2);
}

bool polygonsEdgesCross(List<GeoPoint> a, List<GeoPoint> b) {
  for (var i = 0; i < a.length; i++) {
    final a1 = a[i];
    final a2 = a[(i + 1) % a.length];
    for (var j = 0; j < b.length; j++) {
      if (segmentsIntersect(a1, a2, b[j], b[(j + 1) % b.length])) return true;
    }
  }
  return false;
}
