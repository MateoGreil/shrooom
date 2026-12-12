import 'package:drift/drift.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/utils/new_id.dart';
import '../db/database.dart';

class SpotPart {
  SpotPart({required this.entry, required this.geometry});

  final SpotPartEntry entry;
  final SpotGeometry geometry;
}

class SpotWithParts {
  SpotWithParts({required this.spot, required this.parts});

  final SpotEntry spot;
  final List<SpotPart> parts;
}

class SpotRepository {
  SpotRepository(this._db);

  final AppDatabase _db;

  Stream<List<SpotWithParts>> watchAll() {
    return _watchTrigger().asyncMap((_) => _loadAll());
  }

  Stream<SpotWithParts?> watchById(String spotId) {
    return watchAll().map(
      (spots) => spots.where((spot) => spot.spot.id == spotId).firstOrNull,
    );
  }

  Future<void> rename(String spotId, String? name) async {
    final trimmed = name?.trim();
    await (_db.update(_db.spotsTable)..where((t) => t.id.equals(spotId))).write(
      SpotsTableCompanion(
        name: Value(trimmed?.isEmpty == true ? null : trimmed),
      ),
    );
  }

  Future<void> delete(String spotId) async {
    await _db.transaction(() async {
      await (_db.update(_db.findsTable)..where((t) => t.spotId.equals(spotId)))
          .write(const FindsTableCompanion(spotId: Value(null)));
      await (_db.delete(
        _db.spotsTable,
      )..where((t) => t.id.equals(spotId))).go();
    });
  }

  Stream<void> _watchTrigger() async* {
    yield null;
    yield* _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.spotsTable,
        _db.spotPartsTable,
        _db.spotPartVerticesTable,
      ]),
    );
  }

  Future<List<SpotWithParts>> _loadAll() async {
    final spots = await (_db.select(
      _db.spotsTable,
    )..orderBy([(t) => OrderingTerm(expression: t.createdAt)])).get();
    final parts = await (_db.select(
      _db.spotPartsTable,
    )..orderBy([(t) => OrderingTerm(expression: t.createdAt)])).get();
    final vertices = await (_db.select(
      _db.spotPartVerticesTable,
    )..orderBy([(t) => OrderingTerm(expression: t.position)])).get();

    final verticesByPart = <String, List<SpotPartVertexEntry>>{};
    for (final v in vertices) {
      (verticesByPart[v.partId] ??= []).add(v);
    }
    final partsBySpot = <String, List<SpotPartEntry>>{};
    for (final part in parts) {
      (partsBySpot[part.spotId] ??= []).add(part);
    }

    return [
      for (final spot in spots)
        SpotWithParts(
          spot: spot,
          parts: [
            for (final part in partsBySpot[spot.id] ?? const [])
              if (_geometryOf(part, verticesByPart[part.id] ?? const [])
                  case final geometry?)
                SpotPart(entry: part, geometry: geometry),
          ],
        ),
    ].where((s) => s.parts.isNotEmpty).toList();
  }

  static SpotGeometry? _geometryOf(
    SpotPartEntry entry,
    List<SpotPartVertexEntry> vertices,
  ) {
    switch (entry.kind) {
      case 'point':
        return SpotPoint(
          GeoPoint(entry.centerLatitude!, entry.centerLongitude!),
        );
      case 'circle':
        return SpotCircle(
          GeoPoint(entry.centerLatitude!, entry.centerLongitude!),
          entry.radiusMeters!,
        );
      case 'area':
        return SpotArea(
          vertices.map((v) => GeoPoint(v.latitude, v.longitude)).toList(),
        );
      default:
        return null;
    }
  }

  Future<SpotWithParts?> spotContainingPoint(
    double latitude,
    double longitude,
  ) async {
    final p = GeoPoint(latitude, longitude);
    for (final spot in await _loadAll()) {
      if (spot.parts.any((part) => geometryContains(part.geometry, p))) {
        return spot;
      }
    }
    return null;
  }

  Future<SpotWithParts> upsert(SpotGeometry geometry, {String? name}) {
    return _db.transaction(() async {
      final all = await _loadAll();
      final overlapping = _overlappingSpots(all, geometry);

      String targetId;
      if (overlapping.isEmpty) {
        targetId = newId();
        await _db
            .into(_db.spotsTable)
            .insert(
              SpotsTableCompanion.insert(id: targetId, name: Value(name)),
            );
      } else {
        final target = _pickMergeTarget(overlapping);
        targetId = target.spot.id;
        await _absorbInto(
          target,
          overlapping.where((s) => s.spot.id != targetId),
          fallbackName: name,
        );
      }

      await _insertPart(spotId: targetId, geometry: geometry);
      await _simplify(targetId);
      final spots = await _loadAll();
      return spots.firstWhere((s) => s.spot.id == targetId);
    });
  }

  Future<void> replaceGeometry(String spotId, SpotGeometry geometry) {
    return _db.transaction(() async {
      final all = await _loadAll();
      final current = all.where((s) => s.spot.id == spotId).firstOrNull;
      if (current == null) {
        await upsert(geometry);
        return;
      }
      final overlapping = _overlappingSpots(all, geometry, excludingId: spotId);
      await (_db.delete(
        _db.spotPartsTable,
      )..where((t) => t.spotId.equals(spotId))).go();
      await _insertPart(spotId: spotId, geometry: geometry);
      await _absorbInto(current, overlapping);
      await _simplify(spotId);
    });
  }

  Iterable<SpotWithParts> _overlappingSpots(
    List<SpotWithParts> all,
    SpotGeometry geometry, {
    String? excludingId,
  }) {
    return all.where((spot) {
      if (spot.spot.id == excludingId) return false;
      return spot.parts.any(
        (part) => geometriesOverlap(part.geometry, geometry),
      );
    });
  }

  SpotWithParts _pickMergeTarget(Iterable<SpotWithParts> overlapping) {
    final named = overlapping.where((s) => s.spot.name != null).toList();
    if (named.isNotEmpty) return named.first;
    return overlapping.first;
  }

  Future<void> _absorbInto(
    SpotWithParts target,
    Iterable<SpotWithParts> others, {
    String? fallbackName,
  }) async {
    final targetId = target.spot.id;
    final absorbed = others.toList();
    final targetName =
        target.spot.name ??
        absorbed.map((s) => s.spot.name).nonNulls.firstOrNull ??
        fallbackName;
    if (targetName != null && targetName != target.spot.name) {
      await (_db.update(_db.spotsTable)..where((t) => t.id.equals(targetId)))
          .write(SpotsTableCompanion(name: Value(targetName)));
    }
    for (final other in absorbed) {
      await (_db.update(_db.findsTable)
            ..where((t) => t.spotId.equals(other.spot.id)))
          .write(FindsTableCompanion(spotId: Value(targetId)));
      await (_db.update(_db.spotPartsTable)
            ..where((t) => t.spotId.equals(other.spot.id)))
          .write(SpotPartsTableCompanion(spotId: Value(targetId)));
      await (_db.delete(
        _db.spotsTable,
      )..where((t) => t.id.equals(other.spot.id))).go();
    }
  }

  Future<void> _insertPart({
    required String spotId,
    required SpotGeometry geometry,
  }) async {
    final partId = newId();
    final (kind, centerLat, centerLng, radius) = switch (geometry) {
      SpotPoint(:final center) => (
        'point',
        center.latitude,
        center.longitude,
        null,
      ),
      SpotCircle(:final center, :final radiusMeters) => (
        'circle',
        center.latitude,
        center.longitude,
        radiusMeters,
      ),
      SpotArea() => ('area', null, null, null),
    };
    await _db
        .into(_db.spotPartsTable)
        .insert(
          SpotPartsTableCompanion.insert(
            id: partId,
            spotId: spotId,
            kind: kind,
            centerLatitude: Value(centerLat),
            centerLongitude: Value(centerLng),
            radiusMeters: Value(radius),
          ),
        );
    switch (geometry) {
      case SpotArea(:final points):
        await _db.batch((batch) {
          for (var i = 0; i < points.length; i++) {
            batch.insert(
              _db.spotPartVerticesTable,
              SpotPartVerticesTableCompanion.insert(
                id: newId(),
                partId: partId,
                position: i,
                latitude: points[i].latitude,
                longitude: points[i].longitude,
              ),
            );
          }
        });
      default:
        break;
    }
  }

  Future<void> _simplify(String spotId) async {
    final parts = await (_db.select(
      _db.spotPartsTable,
    )..where((t) => t.spotId.equals(spotId))).get();
    final geometries = <String, SpotGeometry>{};
    final toDelete = <String>{};
    final withVertices = <String, List<SpotPartVertexEntry>>{};
    for (final part in parts) {
      final vertices =
          await (_db.select(_db.spotPartVerticesTable)
                ..where((t) => t.partId.equals(part.id))
                ..orderBy([(t) => OrderingTerm(expression: t.position)]))
              .get();
      withVertices[part.id] = vertices;
      final geometry = _geometryOf(part, vertices);
      if (geometry == null) toDelete.add(part.id);
      if (geometry != null) geometries[part.id] = geometry;
    }

    for (final candidate in parts) {
      if (toDelete.contains(candidate.id)) continue;
      final covered = parts.any(
        (other) =>
            other.id != candidate.id &&
            !toDelete.contains(other.id) &&
            geometryCovers(geometries[other.id]!, geometries[candidate.id]!),
      );
      if (covered) toDelete.add(candidate.id);
    }

    for (final partId in toDelete) {
      await (_db.delete(
        _db.spotPartsTable,
      )..where((t) => t.id.equals(partId))).go();
    }
  }
}
