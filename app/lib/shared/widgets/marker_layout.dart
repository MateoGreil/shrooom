import 'dart:ui';

const _labelMargin = 2.0;

class PointCluster {
  const PointCluster({required this.members, required this.center});

  final List<int> members;
  final Offset center;

  PointCluster merge(PointCluster other) {
    final total = members.length + other.members.length;
    return PointCluster(
      members: [...members, ...other.members],
      center:
          (center * members.length.toDouble() +
              other.center * other.members.length.toDouble()) /
          total.toDouble(),
    );
  }
}

List<PointCluster> clusterPoints(List<Offset> points, double minDistance) {
  final clusters = <PointCluster>[];
  for (var i = 0; i < points.length; i++) {
    var candidate = PointCluster(members: [i], center: points[i]);
    var neighbor = _neighborOf(candidate, clusters, minDistance);
    while (neighbor >= 0) {
      candidate = clusters.removeAt(neighbor).merge(candidate);
      neighbor = _neighborOf(candidate, clusters, minDistance);
    }
    clusters.add(candidate);
  }
  return clusters;
}

int _neighborOf(
  PointCluster candidate,
  List<PointCluster> clusters,
  double minDistance,
) => clusters.indexWhere(
  (cluster) => (cluster.center - candidate.center).distance < minDistance,
);

List<Rect?> placeLabels({
  required List<List<Rect>> candidates,
  required List<Rect> obstacles,
}) {
  final occupied = [...obstacles];
  final placed = <Rect?>[];
  for (final options in candidates) {
    Rect? chosen;
    for (final option in options) {
      final padded = option.inflate(_labelMargin);
      if (occupied.any(padded.overlaps)) continue;
      chosen = option;
      occupied.add(option);
      break;
    }
    placed.add(chosen);
  }
  return placed;
}
