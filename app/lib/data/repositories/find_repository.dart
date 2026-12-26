import 'package:drift/drift.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/utils/new_id.dart';
import '../catalog/catalog_model.dart';
import '../db/database.dart';
import '../photo_store.dart';
import 'spot_repository.dart';
import 'species_repository.dart';

class DraftPhoto {
  DraftPhoto({
    required this.fileName,
    this.latitude,
    this.longitude,
    this.takenAt,
  });

  final String fileName;
  final double? latitude;
  final double? longitude;
  final DateTime? takenAt;
}

class FindDraft {
  FindDraft({
    required this.speciesId,
    this.spotId,
    this.latitude,
    this.longitude,
    this.quantity,
    this.uncertain = false,
    required this.foundAt,
    List<DraftPhoto> photos = const [],
  }) : photos = List.of(photos);

  final String speciesId;
  final String? spotId;
  final double? latitude;
  final double? longitude;
  final int? quantity;
  final bool uncertain;
  final DateTime foundAt;
  final List<DraftPhoto> photos;
}

class FindWithDetails {
  FindWithDetails({
    required this.find,
    required this.species,
    required this.photos,
  });

  final FindEntry find;
  final SpeciesEntry species;
  final List<FindPhotoEntry> photos;
}

class FindRepository {
  FindRepository(this._db, this._photoStore, this._speciesRepository);

  final AppDatabase _db;
  final PhotoStore _photoStore;
  final SpeciesRepository _speciesRepository;

  Future<void> purgeOrphanPhotos() async {
    final query = _db.selectOnly(_db.findPhotosTable)
      ..addColumns([_db.findPhotosTable.fileName]);
    final rows = await query.get();
    await _photoStore.purgeUnreferenced({
      for (final row in rows) row.read(_db.findPhotosTable.fileName)!,
    });
  }

  Stream<List<FindWithDetails>> watchAll() {
    final query = _db.select(_db.findsTable).join([
      innerJoin(
        _db.speciesTable,
        _db.speciesTable.id.equalsExp(_db.findsTable.speciesId),
      ),
      leftOuterJoin(
        _db.findPhotosTable,
        _db.findPhotosTable.findId.equalsExp(_db.findsTable.id),
      ),
    ]);
    query.orderBy([
      OrderingTerm.desc(_db.findsTable.foundAt),
      OrderingTerm.asc(_db.findPhotosTable.createdAt),
      OrderingTerm.asc(_db.findPhotosTable.rowId),
    ]);
    return query.watch().map(_groupRows);
  }

  Stream<FindWithDetails?> watchById(String findId) {
    final query = _db.select(_db.findsTable).join([
      innerJoin(
        _db.speciesTable,
        _db.speciesTable.id.equalsExp(_db.findsTable.speciesId),
      ),
      leftOuterJoin(
        _db.findPhotosTable,
        _db.findPhotosTable.findId.equalsExp(_db.findsTable.id),
      ),
    ])..where(_db.findsTable.id.equals(findId));
    query.orderBy([
      OrderingTerm.desc(_db.findsTable.foundAt),
      OrderingTerm.asc(_db.findPhotosTable.createdAt),
      OrderingTerm.asc(_db.findPhotosTable.rowId),
    ]);
    return query.watch().map(
      (rows) => _groupRows(rows).cast<FindWithDetails?>().firstOrNull,
    );
  }

  Stream<List<FindWithDetails>> watchBySpecies(String speciesId) {
    final query = _db.select(_db.findsTable).join([
      innerJoin(
        _db.speciesTable,
        _db.speciesTable.id.equalsExp(_db.findsTable.speciesId),
      ),
      leftOuterJoin(
        _db.findPhotosTable,
        _db.findPhotosTable.findId.equalsExp(_db.findsTable.id),
      ),
    ])..where(_db.findsTable.speciesId.equals(speciesId));
    query.orderBy([
      OrderingTerm.desc(_db.findsTable.foundAt),
      OrderingTerm.asc(_db.findPhotosTable.createdAt),
      OrderingTerm.asc(_db.findPhotosTable.rowId),
    ]);
    return query.watch().map(_groupRows);
  }

  Stream<List<FindWithDetails>> watchBySpot(String spotId) {
    final query = _db.select(_db.findsTable).join([
      innerJoin(
        _db.speciesTable,
        _db.speciesTable.id.equalsExp(_db.findsTable.speciesId),
      ),
      leftOuterJoin(
        _db.findPhotosTable,
        _db.findPhotosTable.findId.equalsExp(_db.findsTable.id),
      ),
    ])..where(_db.findsTable.spotId.equals(spotId));
    query.orderBy([
      OrderingTerm.desc(_db.findsTable.foundAt),
      OrderingTerm.asc(_db.findPhotosTable.createdAt),
      OrderingTerm.asc(_db.findPhotosTable.rowId),
    ]);
    return query.watch().map(_groupRows);
  }

  List<FindWithDetails> _groupRows(List<TypedResult> rows) {
    final finds = <String, FindWithDetails>{};
    for (final row in rows) {
      final find = row.readTable(_db.findsTable);
      final species = row.readTable(_db.speciesTable);
      final entry = finds.putIfAbsent(
        find.id,
        () => FindWithDetails(find: find, species: species, photos: []),
      );
      final photo = row.readTableOrNull(_db.findPhotosTable);
      if (photo != null) entry.photos.add(photo);
    }
    return finds.values.toList();
  }

  Future<FindEntry> save(FindDraft draft) => _db.transaction(() async {
    await _ensureSpotSpecies(draft.speciesId, draft.spotId);
    final findId = newId();
    await _db
        .into(_db.findsTable)
        .insert(
          FindsTableCompanion.insert(
            id: findId,
            speciesId: draft.speciesId,
            spotId: Value(draft.spotId),
            latitude: Value(draft.latitude),
            longitude: Value(draft.longitude),
            quantity: Value(draft.quantity),
            uncertain: Value(draft.uncertain),
            foundAt: draft.foundAt,
          ),
        );
    for (final photo in draft.photos) {
      await _db
          .into(_db.findPhotosTable)
          .insert(
            FindPhotosTableCompanion.insert(
              id: newId(),
              findId: findId,
              fileName: photo.fileName,
              latitude: Value(photo.latitude),
              longitude: Value(photo.longitude),
              takenAt: Value(photo.takenAt),
            ),
          );
    }
    final find = await (_db.select(
      _db.findsTable,
    )..where((t) => t.id.equals(findId))).getSingle();
    for (final photo in draft.photos) {
      await _photoStore.promoteToPermanent(photo.fileName);
    }
    return find;
  });

  Future<FindEntry> saveWithSpot(
    CatalogSpecies species,
    SpotGeometry? geometry,
    FindDraft Function(String speciesId, String? spotId) build,
  ) => saveWithSpotGeometries(species, [?geometry], build);

  Future<FindEntry> saveWithSpotGeometries(
    CatalogSpecies species,
    List<SpotGeometry> geometries,
    FindDraft Function(String speciesId, String? spotId) build,
  ) {
    return _db.transaction(() async {
      await _speciesRepository.rememberCatalogSpecies(species);
      String? spotId;
      if (geometries.isNotEmpty) {
        spotId = (await SpotRepository(
          _db,
        ).upsertAll(geometries, speciesId: species.id)).spot.id;
      }
      return save(build(species.id, spotId));
    });
  }

  Future<void> delete(String findId) async {
    final find = await (_db.select(
      _db.findsTable,
    )..where((t) => t.id.equals(findId))).getSingleOrNull();
    if (find == null) return;
    final photos = await _db.transaction(() async {
      final rows = await (_db.select(
        _db.findPhotosTable,
      )..where((t) => t.findId.equals(findId))).get();
      await (_db.delete(
        _db.findsTable,
      )..where((t) => t.id.equals(findId))).go();
      await _deleteOrphanSpot(find.spotId);
      await _deleteOrphanSpecies(find.speciesId);
      return rows;
    });
    for (final photo in photos) {
      await _photoStore.deletePermanent(photo.fileName);
    }
  }

  Future<void> _deleteOrphanSpot(String? spotId) async {
    if (spotId == null) return;
    await _db.customUpdate(
      'DELETE FROM spots_table WHERE id = ? '
      'AND NOT EXISTS (SELECT 1 FROM finds_table WHERE spot_id = ?)',
      variables: [Variable.withString(spotId), Variable.withString(spotId)],
      updates: {_db.spotsTable},
    );
  }

  Future<void> attachToSpot(String findId, String? spotId) async {
    await _db.transaction(() async {
      final find = await (_db.select(
        _db.findsTable,
      )..where((t) => t.id.equals(findId))).getSingle();
      await _ensureSpotSpecies(find.speciesId, spotId);
      await (_db.update(_db.findsTable)..where((t) => t.id.equals(findId)))
          .write(FindsTableCompanion(spotId: Value(spotId)));
      if (find.spotId != spotId) await _deleteOrphanSpot(find.spotId);
    });
  }

  Future<void> _ensureSpotSpecies(String speciesId, String? spotId) async {
    if (spotId == null) return;
    final spot = await (_db.select(
      _db.spotsTable,
    )..where((t) => t.id.equals(spotId))).getSingleOrNull();
    if (spot == null) {
      throw ArgumentError.value(spotId, 'spotId', 'Unknown spot');
    }
    if (spot.speciesId == speciesId) return;
    if (spot.speciesId != null) {
      throw StateError('Spot and find species must match');
    }
    final attachedFinds = await (_db.select(
      _db.findsTable,
    )..where((t) => t.spotId.equals(spotId))).get();
    if (attachedFinds.isNotEmpty) {
      throw StateError('A spot with finds must have a species');
    }
    await (_db.update(_db.spotsTable)..where((t) => t.id.equals(spotId))).write(
      SpotsTableCompanion(speciesId: Value(speciesId)),
    );
  }

  Future<void> update(
    String findId, {
    int? quantity,
    bool? uncertain,
    DateTime? foundAt,
  }) async {
    await (_db.update(_db.findsTable)..where((t) => t.id.equals(findId))).write(
      FindsTableCompanion(
        quantity: quantity == null ? const Value.absent() : Value(quantity),
        uncertain: uncertain == null ? const Value.absent() : Value(uncertain),
        foundAt: foundAt == null ? const Value.absent() : Value(foundAt),
      ),
    );
  }

  Future<void> updateLocation(
    String findId, {
    required double? latitude,
    required double? longitude,
    String? spotId,
  }) async {
    await _db.transaction(() async {
      final previous = await (_db.select(
        _db.findsTable,
      )..where((t) => t.id.equals(findId))).getSingle();
      await _ensureSpotSpecies(previous.speciesId, spotId);
      await _writeLocation(
        previous,
        latitude: latitude,
        longitude: longitude,
        spotId: spotId,
      );
    });
  }

  Future<void> updateLocationWithGeometry(
    String findId,
    SpotGeometry? geometry,
  ) async {
    await _db.transaction(() async {
      final previous = await (_db.select(
        _db.findsTable,
      )..where((t) => t.id.equals(findId))).getSingle();
      final center = geometryCenter(geometry);
      final spotId = geometry == null
          ? null
          : (await SpotRepository(
              _db,
            ).upsert(geometry, speciesId: previous.speciesId)).spot.id;
      await _writeLocation(
        previous,
        latitude: center?.latitude,
        longitude: center?.longitude,
        spotId: spotId,
      );
    });
  }

  Future<void> _writeLocation(
    FindEntry previous, {
    required double? latitude,
    required double? longitude,
    required String? spotId,
  }) async {
    await (_db.update(
      _db.findsTable,
    )..where((t) => t.id.equals(previous.id))).write(
      FindsTableCompanion(
        latitude: Value(latitude),
        longitude: Value(longitude),
        spotId: Value(spotId),
      ),
    );
    if (previous.spotId != spotId) await _deleteOrphanSpot(previous.spotId);
  }

  Future<void> clearLocation(String findId) =>
      updateLocation(findId, latitude: null, longitude: null, spotId: null);

  Future<void> incrementQuantity(String findId, {int delta = 1}) {
    return _db.customUpdate(
      'UPDATE finds_table SET quantity = MAX(1, COALESCE(quantity, 1) + ?) '
      'WHERE id = ?',
      variables: [Variable.withInt(delta), Variable.withString(findId)],
      updates: {_db.findsTable},
    );
  }

  Future<void> reassignSpecies(String findId, CatalogSpecies species) async {
    await _db.transaction(() async {
      final previous = await (_db.select(
        _db.findsTable,
      )..where((t) => t.id.equals(findId))).getSingle();
      if (previous.speciesId == species.id) return;
      await _speciesRepository.rememberCatalogSpecies(species);
      final spotId = previous.spotId;
      if (spotId == null) {
        await (_db.update(_db.findsTable)..where((t) => t.id.equals(findId)))
            .write(FindsTableCompanion(speciesId: Value(species.id)));
      } else {
        final spotFinds = await (_db.select(
          _db.findsTable,
        )..where((t) => t.spotId.equals(spotId))).get();
        if (spotFinds.length == 1) {
          await (_db.update(_db.findsTable)..where((t) => t.id.equals(findId)))
              .write(const FindsTableCompanion(spotId: Value(null)));
          await (_db.update(_db.spotsTable)..where((t) => t.id.equals(spotId)))
              .write(SpotsTableCompanion(speciesId: Value(species.id)));
          await (_db.update(
            _db.findsTable,
          )..where((t) => t.id.equals(findId))).write(
            FindsTableCompanion(
              speciesId: Value(species.id),
              spotId: Value(spotId),
            ),
          );
        } else {
          final location = await _detachedLocation(previous, spotId);
          await (_db.update(
            _db.findsTable,
          )..where((t) => t.id.equals(findId))).write(
            FindsTableCompanion(
              speciesId: Value(species.id),
              spotId: const Value(null),
              latitude: Value(location.latitude),
              longitude: Value(location.longitude),
            ),
          );
        }
      }
      await _deleteOrphanSpecies(previous.speciesId);
    });
  }

  Future<({double? latitude, double? longitude})> _detachedLocation(
    FindEntry find,
    String spotId,
  ) async {
    if (find.latitude != null && find.longitude != null) {
      return (latitude: find.latitude, longitude: find.longitude);
    }
    final spot = await SpotRepository(_db).getById(spotId);
    if (spot == null) {
      return (latitude: find.latitude, longitude: find.longitude);
    }
    final center = boundingBoxCenter(
      spot.parts.map((part) => part.geometry).toList(),
    );
    return (latitude: center.latitude, longitude: center.longitude);
  }

  Future<void> _deleteOrphanSpecies(String speciesId) async {
    await _db.customUpdate(
      'DELETE FROM species_table WHERE id = ? '
      'AND NOT EXISTS (SELECT 1 FROM finds_table WHERE species_id = ?) '
      'AND NOT EXISTS (SELECT 1 FROM spots_table WHERE species_id = ?)',
      variables: [
        Variable.withString(speciesId),
        Variable.withString(speciesId),
        Variable.withString(speciesId),
      ],
      updates: {_db.speciesTable},
    );
  }

  Future<void> addPhoto(String findId, DraftPhoto photo) async {
    await _db
        .into(_db.findPhotosTable)
        .insert(
          FindPhotosTableCompanion.insert(
            id: newId(),
            findId: findId,
            fileName: photo.fileName,
            latitude: Value(photo.latitude),
            longitude: Value(photo.longitude),
            takenAt: Value(photo.takenAt),
          ),
        );
    await _photoStore.promoteToPermanent(photo.fileName);
  }
}
