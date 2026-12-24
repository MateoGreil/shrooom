import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/shared/widgets/marker_layout.dart';

void main() {
  test('des points éloignés restent séparés', () {
    final clusters = clusterPoints(const [Offset.zero, Offset(40, 0)], 36);

    expect(
      [for (final c in clusters) c.members],
      [
        [0],
        [1],
      ],
    );
  });

  test('des points proches forment un groupe centré sur leur moyenne', () {
    final clusters = clusterPoints(const [Offset.zero, Offset(20, 10)], 36);

    expect(clusters.single.members, [0, 1]);
    expect(clusters.single.center, const Offset(10, 5));
  });

  test('deux groupes ne finissent jamais à portée l\'un de l\'autre', () {
    final points = [
      for (var i = 0; i < 60; i++)
        Offset((i * 37 % 200).toDouble(), (i * 53 % 200).toDouble()),
    ];
    final clusters = clusterPoints(points, 36);

    expect([for (final c in clusters) ...c.members]..sort(), [
      for (var i = 0; i < points.length; i++) i,
    ]);
    for (final a in clusters) {
      for (final b in clusters) {
        if (identical(a, b)) continue;
        expect((a.center - b.center).distance, greaterThanOrEqualTo(36));
      }
    }
  });

  test('une distance nulle ne regroupe rien', () {
    expect(clusterPoints(const [Offset.zero, Offset.zero], 0), hasLength(2));
  });

  test('un libellé est masqué par un obstacle ou un libellé déjà placé', () {
    const first = Rect.fromLTWH(0, 0, 50, 20);
    const overlapping = Rect.fromLTWH(40, 0, 50, 20);
    const blocked = Rect.fromLTWH(200, 0, 50, 20);
    const free = Rect.fromLTWH(0, 100, 50, 20);

    expect(
      placeLabels(
        candidates: const [
          [first],
          [overlapping],
          [blocked],
          [free],
        ],
        obstacles: const [Rect.fromLTWH(210, 5, 10, 10)],
      ),
      [first, null, null, free],
    );
  });

  test('un libellé prend la première position libre', () {
    const taken = Rect.fromLTWH(0, 0, 50, 20);
    const above = Rect.fromLTWH(0, -30, 50, 20);

    expect(
      placeLabels(
        candidates: const [
          [taken, above],
        ],
        obstacles: const [taken],
      ),
      [above],
    );
  });
}
