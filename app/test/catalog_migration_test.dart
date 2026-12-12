import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/data/catalog/catalog_favorites_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';

import 'support/catalog_fixtures.dart';

const _harvestTables = [
  'species_table',
  'spots_table',
  'spot_parts_table',
  'spot_part_vertices_table',
  'finds_table',
  'find_photos_table',
];

const _completePhotoName = 'v2-complete.jpg';
const _photoBytes = [1, 2, 3];

Future<Directory> _testDirectory() async {
  final directory = await Directory.systemTemp.createTemp('shrooom-migration');
  addTearDown(() => directory.delete(recursive: true));
  return directory;
}

Future<({AppDatabase db, Map<String, List<Map<String, Object?>>> before})>
_restoreFixture(File file, PhotoStore store, int version) async {
  final sql = await File('test/fixtures/drift/v$version.sql').readAsString();
  final before = <String, List<Map<String, Object?>>>{};
  final db = AppDatabase.forTesting(
    NativeDatabase(
      file,
      setup: (sqlite) {
        final foreignKeys = sqlite
            .select('PRAGMA foreign_keys')
            .single['foreign_keys'];
        sqlite.execute(sql);
        sqlite.execute('PRAGMA foreign_keys = $foreignKeys');
        expect(
          sqlite.select('PRAGMA user_version').single['user_version'],
          version,
        );
        expect(
          sqlite.select(
            "SELECT name FROM sqlite_master WHERE name = 'catalog_favorites_table'",
          ),
          isEmpty,
        );
        expect(sqlite.select('PRAGMA foreign_key_check'), isEmpty);
        for (final table in _harvestTables) {
          before[table] = sqlite
              .select('SELECT * FROM $table ORDER BY id')
              .map((row) => Map<String, Object?>.of(row))
              .toList();
          expect(before[table], isNotEmpty);
        }
      },
    ),
  );
  return (db: db, before: before);
}

Future<void> _expectCurrentSchema(AppDatabase db) async {
  final version = await db.customSelect('PRAGMA user_version').getSingle();
  expect(version.read<int>('user_version'), 3);
  expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
}

Future<void> _writePermanentPhoto(Directory directory, String name) async {
  final file = File('${directory.path}/photos/$name');
  await file.parent.create(recursive: true);
  await file.writeAsBytes(_photoBytes);
}

Future<String> _temporaryPhoto(PhotoStore store) async {
  final file = await store.saveTemporary(
    Uint8List.fromList(_photoBytes),
    fileExtension: 'jpg',
  );
  return file.uri.pathSegments.last;
}

Future<void> _expectCompleteFind(
  AppDatabase db,
  PhotoStore store,
  Map<String, List<Map<String, Object?>>> before,
) async {
  for (final table in _harvestTables) {
    final rows = await db
        .customSelect('SELECT * FROM $table ORDER BY id')
        .get();
    expect(rows.map((row) => row.data), before[table], reason: table);
  }
  expect(
    await store.permanentFile(_completePhotoName)?.readAsBytes(),
    _photoBytes,
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'v1 cutover removes legacy finds and only their unnamed spots',
    () async {
      final directory = await _testDirectory();
      final file = File('${directory.path}/shrooom.sqlite');
      final store = PhotoStore(directory);
      const legacyPhotos = ['v1-named.jpg', 'v1-auto.jpg'];
      for (final photo in legacyPhotos) {
        await _writePermanentPhoto(directory, photo);
      }
      final (:db, :before) = await _restoreFixture(file, store, 1);
      addTearDown(db.close);

      await _expectCurrentSchema(db);
      await FindRepository(
        db,
        store,
        SpeciesRepository(db),
      ).purgeOrphanPhotos();
      expect(await CatalogFavoritesRepository(db).watchIds().first, isEmpty);
      for (final table in [
        'species_table',
        'finds_table',
        'find_photos_table',
      ]) {
        expect(await db.customSelect('SELECT * FROM $table').get(), isEmpty);
      }
      for (final photo in legacyPhotos) {
        expect(store.permanentFile(photo), isNull);
      }
      for (final table in [
        'spots_table',
        'spot_parts_table',
        'spot_part_vertices_table',
      ]) {
        final rows = await db
            .customSelect('SELECT * FROM $table ORDER BY id')
            .get();
        final preserved = before[table]!.where(
          (row) => !(row['id'] as String).startsWith('auto-'),
        );
        expect(rows.map((row) => row.data), preserved, reason: table);
      }
    },
  );

  test('v2 upgrade and v3 restart clear interrupted promotions but keep complete finds', () async {
    final directory = await _testDirectory();
    final file = File('${directory.path}/shrooom.sqlite');
    final store = PhotoStore(directory);
    await _writePermanentPhoto(directory, _completePhotoName);
    final draftBeforePromotion = await _temporaryPhoto(store);
    final interruptedPromotion = await _temporaryPhoto(store);
    await store.promoteToPermanent(interruptedPromotion);
    await store.purgeTemporary();
    expect(store.temporaryFile(draftBeforePromotion), isNull);
    expect(store.permanentFile(interruptedPromotion), isNotNull);

    final (:db, :before) = await _restoreFixture(file, store, 2);
    try {
      await _expectCurrentSchema(db);
      final favorites = CatalogFavoritesRepository(db);
      expect(await favorites.watchIds().first, isEmpty);
      await favorites.toggle('boletus-betulicola');
      await _expectCompleteFind(db, store, before);
      await FindRepository(
        db,
        store,
        SpeciesRepository(db),
      ).purgeOrphanPhotos();
      expect(store.permanentFile(interruptedPromotion), isNull);
    } finally {
      await db.close();
    }

    final anotherInterruptedPromotion = await _temporaryPhoto(store);
    await store.promoteToPermanent(anotherInterruptedPromotion);
    final reopened = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(reopened.close);
    await _expectCurrentSchema(reopened);
    await _expectCompleteFind(reopened, store, before);
    expect(await CatalogFavoritesRepository(reopened).watchIds().first, {
      'boletus-betulicola',
    });
    await FindRepository(
      reopened,
      store,
      SpeciesRepository(reopened),
    ).purgeOrphanPhotos();
    expect(store.permanentFile(anotherInterruptedPromotion), isNull);
  });

  test('startup refresh can be the first access to a v2 database', () async {
    final directory = await _testDirectory();
    final file = File('${directory.path}/shrooom.sqlite');
    final store = PhotoStore(directory);
    await _writePermanentPhoto(directory, _completePhotoName);
    final (:db, :before) = await _restoreFixture(file, store, 2);
    addTearDown(db.close);
    final species = SpeciesRepository(db);

    await species.refreshCatalogNames(
      () async => [
        testCatalogSpecies(
          'boletus-betulicola',
          'Boletus betulicola',
          'Cèpe des bouleaux',
        ),
      ],
    );

    await _expectCurrentSchema(db);
    final find = (await FindRepository(
      db,
      store,
      species,
    ).watchAll().first).single;
    expect(before['species_table']!.single['name'], 'Cèpe de Bordeaux');
    expect(find.species.id, 'boletus-betulicola');
    expect(find.species.name, 'Cèpe des bouleaux');
    expect(find.species.nameKey, 'cèpe des bouleaux');
    expect(find.find.speciesId, find.species.id);
    expect(find.photos.single.fileName, _completePhotoName);
    expect(
      await store.permanentFile(_completePhotoName)?.readAsBytes(),
      _photoBytes,
    );
  });
}
