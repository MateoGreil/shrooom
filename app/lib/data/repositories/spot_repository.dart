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

/// Spots = une ou plusieurs parties (point, cercle, zone).
///
/// À la sauvegarde d'une géométrie ([upsert]) :
/// - si elle chevauche un spot existant, elle fusionne dedans (nouvelle
///   partie) — si elle chevauche plusieurs spots, ils fusionnent en un seul ;
/// - sinon un nouveau spot est créé ;
/// - puis les parties intégralement recouvertes par une autre sont
///   supprimées (simplification, ex. cercle ⊂ zone).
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

  /// Supprime le spot : les récoltes liées sont détachées (elles gardent
  /// leur position et deviennent des pins isolés sur la carte).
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
              SpotPart(
                entry: part,
                geometry: _geometryOf(
                  part,
                  verticesByPart[part.id] ?? const [],
                ),
              ),
          ],
        ),
    ].where((s) => s.parts.isNotEmpty).toList();
  }

  static SpotGeometry _geometryOf(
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
        throw StateError('Type de partie inconnu : ${entry.kind}');
    }
  }

  /// Le spot qui contient ce point (pour rattacher une trouvaille), sinon null.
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

  /// Sauvegarde une géométrie de spot : fusionne dans un spot chevauché
  /// (ou en crée un nouveau), puis simplifie les parties.
  Future<SpotWithParts> upsert(SpotGeometry geometry, {String? name}) {
    return _db.transaction(() async {
      final all = await _loadAll();
      final overlapping = all.where(
        (s) =>
            s.parts.any((part) => geometriesOverlap(part.geometry, geometry)),
      );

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
        final otherSpots = overlapping
            .where((s) => s.spot.id != targetId)
            .map((s) => s.spot.id)
            .toList();
        if (otherSpots.isNotEmpty) {
          final targetName = target.spot.name ?? name;
          if (targetName != null) {
            await (_db.update(_db.spotsTable)
                  ..where((t) => t.id.equals(targetId)))
                .write(SpotsTableCompanion(name: Value(targetName)));
          }
          for (final otherId in otherSpots) {
            await (_db.update(_db.findsTable)
                  ..where((t) => t.spotId.equals(otherId)))
                .write(FindsTableCompanion(spotId: Value(targetId)));
            await (_db.update(_db.spotPartsTable)
                  ..where((t) => t.spotId.equals(otherId)))
                .write(SpotPartsTableCompanion(spotId: Value(targetId)));
            await (_db.delete(
              _db.spotsTable,
            )..where((t) => t.id.equals(otherId))).go();
          }
        } else if (name != null && target.spot.name == null) {
          await (_db.update(_db.spotsTable)
                ..where((t) => t.id.equals(targetId)))
              .write(SpotsTableCompanion(name: Value(name)));
        }
      }

      await _insertPart(spotId: targetId, geometry: geometry);
      await _simplify(targetId);
      final spots = await _loadAll();
      return spots.firstWhere((s) => s.spot.id == targetId);
    });
  }

  SpotWithParts _pickMergeTarget(Iterable<SpotWithParts> overlapping) {
    final named = overlapping.where((s) => s.spot.name != null).toList();
    if (named.isNotEmpty) return named.first;
    return overlapping.first;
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

  /// Supprime toute partie intégralement recouverte par une autre.
  Future<void> _simplify(String spotId) async {
    final parts = await (_db.select(
      _db.spotPartsTable,
    )..where((t) => t.spotId.equals(spotId))).get();
    final geometries = <String, SpotGeometry>{};
    final withVertices = <String, List<SpotPartVertexEntry>>{};
    for (final part in parts) {
      final vertices =
          await (_db.select(_db.spotPartVerticesTable)
                ..where((t) => t.partId.equals(part.id))
                ..orderBy([(t) => OrderingTerm(expression: t.position)]))
              .get();
      withVertices[part.id] = vertices;
      geometries[part.id] = _geometryOf(part, vertices);
    }

    final toDelete = <String>{};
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
