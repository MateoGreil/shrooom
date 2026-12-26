import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/repositories/spot_repository.dart';

void main() {
  test(
    'upsertAll keeps every photo point in one spot, even nearby points',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repository = SpotRepository(db);

      final spot = await repository.upsertAll([
        const SpotPoint(GeoPoint(48.0, 2.0)),
        const SpotPoint(GeoPoint(48.00001, 2.00001)),
        const SpotPoint(GeoPoint(48.00002, 2.00002)),
      ]);

      expect(spot.parts, hasLength(3));
      expect(
        spot.parts.map((part) => part.geometry),
        everyElement(isA<SpotPoint>()),
      );
      expect((await repository.watchAll().first).single.spot.id, spot.spot.id);
    },
  );

  test('upsertAll also groups disjoint points into one spot', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = SpotRepository(db);

    final spot = await repository.upsertAll([
      const SpotPoint(GeoPoint(48.0, 2.0)),
      const SpotPoint(GeoPoint(49.0, 3.0)),
    ]);

    expect(spot.parts, hasLength(2));
    expect((await repository.watchAll().first), hasLength(1));
  });
}
