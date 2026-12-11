import 'package:drift/drift.dart';

import '../../core/utils/geo_utils.dart';
import '../../core/utils/new_id.dart';
import '../db/database.dart';

class SpotRepository {
  SpotRepository(this._db);

  final AppDatabase _db;

  Stream<List<SpotEntry>> watchAll() {
    return (_db.select(_db.spotsTable)
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .watch();
  }

  Future<SpotEntry> create({
    String? name,
    required double latitude,
    required double longitude,
  }) async {
    final id = newId();
    await _db.into(_db.spotsTable).insert(
          SpotsTableCompanion.insert(
            id: id,
            latitude: latitude,
            longitude: longitude,
            name: Value(name),
          ),
        );
    return SpotEntry(
      id: id,
      name: name,
      latitude: latitude,
      longitude: longitude,
      createdAt: DateTime.now(),
    );
  }

  Future<void> rename(String spotId, String? name) async {
    await (_db.update(_db.spotsTable)..where((t) => t.id.equals(spotId)))
        .write(SpotsTableCompanion(name: Value(name)));
  }

  Future<void> delete(String spotId) async {
    await (_db.update(_db.findsTable)..where((t) => t.spotId.equals(spotId)))
        .write(const FindsTableCompanion(spotId: Value(null)));
    await (_db.delete(_db.spotsTable)..where((t) => t.id.equals(spotId))).go();
  }

  Future<SpotEntry?> nearest(
    double latitude,
    double longitude, {
    double maxRadiusMeters = 150,
  }) async {
    final spots = await (_db.select(_db.spotsTable)).get();
    SpotEntry? best;
    double bestDistance = double.infinity;
    for (final spot in spots) {
      final d = distanceMeters(latitude, longitude, spot.latitude, spot.longitude);
      if (d < bestDistance) {
        bestDistance = d;
        best = spot;
      }
    }
    if (best != null && bestDistance <= maxRadiusMeters) return best;
    return null;
  }
}
