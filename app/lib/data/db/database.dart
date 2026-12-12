import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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
  TextColumn get name => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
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
  TextColumn get spotId => text().nullable().references(SpotsTable, #id)();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  IntColumn get quantity => integer().nullable()();
  BoolColumn get uncertain => boolean().withDefault(const Constant(false))();
  DateTimeColumn get foundAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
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

@DriftDatabase(
  tables: [
    SpeciesTable,
    SpotsTable,
    SpotPartsTable,
    SpotPartVerticesTable,
    FindsTable,
    FindPhotosTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @visibleForTesting
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static LazyDatabase _openConnection() => LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'shrooom.sqlite'));
    return NativeDatabase(file);
  });
}

extension FindQuantity on FindEntry {
  int get count => quantity ?? 1;
}
