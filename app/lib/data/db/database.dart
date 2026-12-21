import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/utils/new_id.dart';

part 'database.g.dart';

@DataClassName('SpeciesEntry')
class SpeciesTable extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameKey => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SpotEntry')
class SpotsTable extends Table {
  TextColumn get id => text()();
  TextColumn get speciesId => text().nullable().references(SpeciesTable, #id)();
  TextColumn get name => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {id, speciesId},
  ];
}

@DataClassName('SpotPartEntry')
class SpotPartsTable extends Table {
  TextColumn get id => text()();
  TextColumn get spotId =>
      text().references(SpotsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  RealColumn get centerLatitude => real().nullable()();
  RealColumn get centerLongitude => real().nullable()();
  RealColumn get radiusMeters => real().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SpotPartVertexEntry')
class SpotPartVerticesTable extends Table {
  TextColumn get id => text()();
  TextColumn get partId =>
      text().references(SpotPartsTable, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('FindEntry')
class FindsTable extends Table {
  TextColumn get id => text()();
  TextColumn get speciesId => text().references(SpeciesTable, #id)();
  TextColumn get spotId => text().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  IntColumn get quantity => integer().nullable()();
  BoolColumn get uncertain => boolean().withDefault(const Constant(false))();
  DateTimeColumn get foundAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (spot_id, species_id) '
        'REFERENCES spots_table (id, species_id)',
  ];
}

@DataClassName('FindPhotoEntry')
class FindPhotosTable extends Table {
  TextColumn get id => text()();
  TextColumn get findId =>
      text().references(FindsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get fileName => text()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  DateTimeColumn get takenAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CatalogFavoriteEntry')
class CatalogFavoritesTable extends Table {
  TextColumn get speciesId => text()();

  @override
  Set<Column> get primaryKey => {speciesId};
}

@DriftDatabase(
  tables: [
    SpeciesTable,
    SpotsTable,
    SpotPartsTable,
    SpotPartVerticesTable,
    FindsTable,
    FindPhotosTable,
    CatalogFavoritesTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @visibleForTesting
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      await customStatement('PRAGMA foreign_keys = OFF');
      try {
        await transaction(() async {
          if (from < 2) await _purgeLegacySpecies();
          if (from < 3) await migrator.createTable(catalogFavoritesTable);
          if (from < 4) await _migrateSpotSpecies(migrator);
        });
      } finally {
        await customStatement('PRAGMA foreign_keys = ON');
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _migrateSpotSpecies(Migrator migrator) async {
    await migrator.alterTable(
      TableMigration(spotsTable, newColumns: [spotsTable.speciesId]),
    );

    final spots = await select(spotsTable).get();
    for (final spot in spots) {
      final finds =
          await (select(findsTable)
                ..where((find) => find.spotId.equals(spot.id))
                ..orderBy([
                  (find) => OrderingTerm(expression: find.foundAt),
                  (find) => OrderingTerm(expression: find.createdAt),
                  (find) => OrderingTerm(expression: find.id),
                ]))
              .get();
      final speciesIds = finds.map((find) => find.speciesId).toSet().toList()
        ..sort();
      if (speciesIds.isEmpty) continue;

      await (update(spotsTable)..where((row) => row.id.equals(spot.id))).write(
        SpotsTableCompanion(speciesId: Value(speciesIds.first)),
      );
      for (final speciesId in speciesIds.skip(1)) {
        final cloneId = newId();
        await into(spotsTable).insert(
          SpotsTableCompanion.insert(
            id: cloneId,
            speciesId: Value(speciesId),
            name: Value(spot.name),
            createdAt: Value(spot.createdAt),
          ),
        );
        await _cloneSpotGeometry(spot.id, cloneId);
        await (update(findsTable)
              ..where((find) => find.spotId.equals(spot.id))
              ..where((find) => find.speciesId.equals(speciesId)))
            .write(FindsTableCompanion(spotId: Value(cloneId)));
      }
    }

    await migrator.alterTable(TableMigration(findsTable));
  }

  Future<void> _cloneSpotGeometry(String sourceId, String targetId) async {
    final parts = await (select(
      spotPartsTable,
    )..where((part) => part.spotId.equals(sourceId))).get();
    for (final part in parts) {
      final partId = newId();
      await into(spotPartsTable).insert(
        SpotPartsTableCompanion.insert(
          id: partId,
          spotId: targetId,
          kind: part.kind,
          centerLatitude: Value(part.centerLatitude),
          centerLongitude: Value(part.centerLongitude),
          radiusMeters: Value(part.radiusMeters),
          createdAt: Value(part.createdAt),
        ),
      );
      final vertices =
          await (select(spotPartVerticesTable)
                ..where((vertex) => vertex.partId.equals(part.id))
                ..orderBy([
                  (vertex) => OrderingTerm(expression: vertex.position),
                ]))
              .get();
      await batch((batch) {
        for (final vertex in vertices) {
          batch.insert(
            spotPartVerticesTable,
            SpotPartVerticesTableCompanion.insert(
              id: newId(),
              partId: partId,
              position: vertex.position,
              latitude: vertex.latitude,
              longitude: vertex.longitude,
            ),
          );
        }
      });
    }
  }

  Future<void> _purgeLegacySpecies() async {
    final legacySpots = await customSelect(
      'SELECT id FROM spots_table WHERE name IS NULL AND '
      'EXISTS (SELECT 1 FROM finds_table WHERE spot_id = spots_table.id)',
    ).map((row) => row.read<String>('id')).get();
    await delete(findPhotosTable).go();
    await delete(findsTable).go();
    await delete(speciesTable).go();
    for (final id in legacySpots) {
      final parts = selectOnly(spotPartsTable)
        ..addColumns([spotPartsTable.id])
        ..where(spotPartsTable.spotId.equals(id));
      await (delete(
        spotPartVerticesTable,
      )..where((vertex) => vertex.partId.isInQuery(parts))).go();
      await (delete(
        spotPartsTable,
      )..where((part) => part.spotId.equals(id))).go();
      await (delete(spotsTable)..where((spot) => spot.id.equals(id))).go();
    }
  }

  static LazyDatabase _openConnection() => LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'shrooom.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

extension FindQuantity on FindEntry {
  int get count => quantity ?? 1;
}
