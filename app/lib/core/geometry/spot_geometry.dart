class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

sealed class SpotGeometry {
  const SpotGeometry();
}

class SpotPoint extends SpotGeometry {
  const SpotPoint(this.center);

  final GeoPoint center;
}

class SpotCircle extends SpotGeometry {
  const SpotCircle(this.center, this.radiusMeters);

  final GeoPoint center;
  final double radiusMeters;
}

class SpotArea extends SpotGeometry {
  const SpotArea(this.points);

  final List<GeoPoint> points;
}

const double pointContainmentMeters = 50;
