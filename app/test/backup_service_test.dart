import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shrooom/data/backup/backup_codec.dart';
import 'package:shrooom/data/backup/backup_model.dart';
import 'package:shrooom/data/backup/backup_service.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';

import 'support/widget_test_support.dart';

const _photoBytes = [0, 1, 2, 3, 254, 255];

Future<void> _insertSourceData(AppDatabase db, Directory directory) async {
  final photo = File(p.join(directory.path, 'photos', 'source.jpg'));
  await photo.parent.create(recursive: true);
  await photo.writeAsBytes(_photoBytes);

  await db
      .into(db.speciesTable)
      .insert(SpeciesEntry(id: 'cepe', name: 'Cèpe', nameKey: 'cèpe'));
  await db
      .into(db.speciesTable)
      .insert(SpeciesEntry(id: 'girolle', name: 'Girolle', nameKey: 'girolle'));
  await db
      .into(db.spotsTable)
      .insert(
        SpotEntry(
          id: 'spot-area',
          speciesId: 'cepe',
          name: 'Coin à cèpes',
          createdAt: DateTime.utc(2026, 1, 2, 3, 4, 5),
        ),
      );
  await db
      .into(db.spotsTable)
      .insert(
        SpotEntry(
          id: 'spot-empty',
          speciesId: null,
          name: null,
          createdAt: DateTime.utc(2026, 1, 3, 3, 4, 5),
        ),
      );
  await db
      .into(db.spotPartsTable)
      .insert(
        SpotPartEntry(
          id: 'part-area',
          spotId: 'spot-area',
          kind: 'area',
          centerLatitude: null,
          centerLongitude: null,
          radiusMeters: null,
          createdAt: DateTime.utc(2026, 1, 2, 3, 4, 6),
        ),
      );
  for (var index = 0; index < 3; index++) {
    await db
        .into(db.spotPartVerticesTable)
        .insert(
          SpotPartVertexEntry(
            id: 'vertex-$index',
            partId: 'part-area',
            position: index,
            latitude: 48.0 + index / 1000,
            longitude: 2.0 + index / 1000,
          ),
        );
  }
  await db
      .into(db.findsTable)
      .insert(
        FindEntry(
          id: 'find-1',
          speciesId: 'cepe',
          spotId: 'spot-area',
          latitude: 48.001,
          longitude: 2.001,
          quantity: 2,
          uncertain: false,
          foundAt: DateTime.utc(2026, 2, 3, 4, 5, 6),
          createdAt: DateTime.utc(2026, 2, 3, 4, 6, 6),
        ),
      );
  await db
      .into(db.findsTable)
      .insert(
        FindEntry(
          id: 'find-2',
          speciesId: 'girolle',
          spotId: null,
          latitude: null,
          longitude: null,
          quantity: null,
          uncertain: true,
          foundAt: DateTime.utc(2026, 2, 4, 4, 5, 6),
          createdAt: DateTime.utc(2026, 2, 4, 4, 6, 6),
        ),
      );
  await db
      .into(db.findPhotosTable)
      .insert(
        FindPhotoEntry(
          id: 'photo-1',
          findId: 'find-1',
          fileName: 'source.jpg',
          latitude: 48.001,
          longitude: 2.001,
          takenAt: DateTime.utc(2026, 2, 3, 4, 5, 5),
          createdAt: DateTime.utc(2026, 2, 3, 4, 6, 7),
        ),
      );
  await db
      .into(db.catalogFavoritesTable)
      .insert(CatalogFavoriteEntry(speciesId: 'cepe'));
  await db
      .into(db.catalogFavoritesTable)
      .insert(CatalogFavoriteEntry(speciesId: 'retired-species'));
}

Future<Map<String, Object?>> _snapshot(
  AppDatabase db,
  Directory directory,
) async {
  final photoDir = Directory(p.join(directory.path, 'photos'));
  final photos = <String, List<int>>{};
  if (photoDir.existsSync()) {
    await for (final entity in photoDir.list()) {
      if (entity is File) {
        photos[p.basename(entity.path)] = await entity.readAsBytes();
      }
    }
  }
  return {
    'species': [
      for (final row in await db.select(db.speciesTable).get()) row.toJson(),
    ],
    'spots': [
      for (final row in await db.select(db.spotsTable).get()) row.toJson(),
    ],
    'parts': [
      for (final row in await db.select(db.spotPartsTable).get()) row.toJson(),
    ],
    'vertices': [
      for (final row in await db.select(db.spotPartVerticesTable).get())
        row.toJson(),
    ],
    'finds': [
      for (final row in await db.select(db.findsTable).get()) row.toJson(),
    ],
    'photoRows': [
      for (final row in await db.select(db.findPhotosTable).get()) row.toJson(),
    ],
    'favorites': [
      for (final row in await db.select(db.catalogFavoritesTable).get())
        row.toJson(),
    ],
    'photos': photos,
  };
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase sourceDb;
  late AppDatabase targetDb;
  late Directory sourceDir;
  late Directory targetDir;
  late PhotoStore targetStore;
  late BackupService sourceBackup;
  late BackupService targetBackup;

  setUp(() {
    sourceDb = openTestDatabase();
    targetDb = openTestDatabase();
    sourceDir = Directory.systemTemp.createTempSync('shrooom-backup-source');
    targetDir = Directory.systemTemp.createTempSync('shrooom-backup-target');
    targetStore = PhotoStore(targetDir);
    sourceBackup = BackupService(sourceDb, PhotoStore(sourceDir), sourceDir);
    targetBackup = BackupService(targetDb, targetStore, targetDir);
  });

  tearDown(() async {
    await sourceDb.close();
    await targetDb.close();
    await sourceDir.delete(recursive: true);
    await targetDir.delete(recursive: true);
  });

  test('round trip restores every table and the photo bytes', () async {
    await _insertSourceData(sourceDb, sourceDir);

    final bytes = await sourceBackup.createBackup();
    await targetBackup.restoreBackup(bytes);

    expect(
      await targetDb.select(targetDb.speciesTable).get(),
      await sourceDb.select(sourceDb.speciesTable).get(),
    );
    expect(
      await targetDb.select(targetDb.spotsTable).get(),
      await sourceDb.select(sourceDb.spotsTable).get(),
    );
    expect(
      await targetDb.select(targetDb.spotPartsTable).get(),
      await sourceDb.select(sourceDb.spotPartsTable).get(),
    );
    expect(
      await targetDb.select(targetDb.spotPartVerticesTable).get(),
      await sourceDb.select(sourceDb.spotPartVerticesTable).get(),
    );
    expect(
      await targetDb.select(targetDb.findsTable).get(),
      await sourceDb.select(sourceDb.findsTable).get(),
    );
    expect(
      await targetDb.select(targetDb.catalogFavoritesTable).get(),
      await sourceDb.select(sourceDb.catalogFavoritesTable).get(),
    );

    final sourcePhoto = await sourceDb
        .select(sourceDb.findPhotosTable)
        .getSingle();
    final targetPhoto = await targetDb
        .select(targetDb.findPhotosTable)
        .getSingle();
    expect(targetPhoto.copyWith(fileName: sourcePhoto.fileName), sourcePhoto);
    expect(
      await targetStore.permanentFile(targetPhoto.fileName)!.readAsBytes(),
      Uint8List.fromList(_photoBytes),
    );
    expect(
      await targetDb.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
  });

  test('reimporting the same backup is idempotent', () async {
    await _insertSourceData(sourceDb, sourceDir);
    final bytes = await sourceBackup.createBackup();
    await targetBackup.restoreBackup(bytes);
    final before = await _snapshot(targetDb, targetDir);

    final result = await targetBackup.restoreBackup(bytes);

    expect(result.added, 0);
    expect(result.restoredPhotos, 0);
    expect(await _snapshot(targetDb, targetDir), before);
  });

  test('conflicting IDs preserve local data and remain idempotent', () async {
    await _insertSourceData(sourceDb, sourceDir);
    await _insertSourceData(targetDb, targetDir);
    await (targetDb.update(
      targetDb.speciesTable,
    )..where((row) => row.id.equals('cepe'))).write(
      SpeciesTableCompanion(
        name: const Value('Cèpe local'),
        nameKey: const Value('cèpe local'),
      ),
    );
    await (targetDb.update(targetDb.spotsTable)
          ..where((row) => row.id.equals('spot-area')))
        .write(const SpotsTableCompanion(name: Value('Spot local')));
    await (targetDb.update(targetDb.findsTable)
          ..where((row) => row.id.equals('find-1')))
        .write(const FindsTableCompanion(quantity: Value(99)));
    await File(p.join(targetDir.path, 'photos', 'source.jpg'))
        .writeAsBytes([9, 9, 9]);
    final bytes = await sourceBackup.createBackup();

    await targetBackup.restoreBackup(bytes);

    expect(await targetDb.select(targetDb.speciesTable).get(), hasLength(2));
    expect(
      (await targetDb.select(targetDb.speciesTable).get())
          .singleWhere((row) => row.id == 'cepe')
          .name,
      'Cèpe local',
    );
    expect(await targetDb.select(targetDb.spotsTable).get(), hasLength(3));
    expect(await targetDb.select(targetDb.spotPartsTable).get(), hasLength(2));
    expect(
      await targetDb.select(targetDb.spotPartVerticesTable).get(),
      hasLength(6),
    );
    expect(await targetDb.select(targetDb.findsTable).get(), hasLength(3));
    expect(await targetDb.select(targetDb.findPhotosTable).get(), hasLength(2));

    final localFind = await (targetDb.select(
      targetDb.findsTable,
    )..where((row) => row.id.equals('find-1'))).getSingle();
    expect(localFind.quantity, 99);
    expect(localFind.spotId, 'spot-area');
    final importedFind = (await targetDb.select(targetDb.findsTable).get())
        .singleWhere((row) => row.id != 'find-1' && row.quantity == 2);
    expect(importedFind.spotId, isNot('spot-area'));
    final localPhoto = await (targetDb.select(
      targetDb.findPhotosTable,
    )..where((row) => row.id.equals('photo-1'))).getSingle();
    expect(
      await targetStore.permanentFile(localPhoto.fileName)!.readAsBytes(),
      [9, 9, 9],
    );
    final importedPhoto =
        (await targetDb.select(targetDb.findPhotosTable).get()).singleWhere(
          (row) => row.id != 'photo-1',
        );
    expect(importedPhoto.findId, importedFind.id);
    expect(
      await targetStore.permanentFile(importedPhoto.fileName)!.readAsBytes(),
      _photoBytes,
    );
    expect(
      await targetDb.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );

    final before = await _snapshot(targetDb, targetDir);
    final secondResult = await targetBackup.restoreBackup(bytes);
    expect(secondResult.added, 0);
    expect(await _snapshot(targetDb, targetDir), before);
  });

  test(
    'reimport restores a missing photo without duplicating its row',
    () async {
      await _insertSourceData(sourceDb, sourceDir);
      final bytes = await sourceBackup.createBackup();
      await targetBackup.restoreBackup(bytes);
      final photo = await targetDb.select(targetDb.findPhotosTable).getSingle();
      await targetStore.permanentFile(photo.fileName)!.delete();
      final rowsBefore = await _snapshot(targetDb, targetDir);

      final result = await targetBackup.restoreBackup(bytes);

      expect(result.added, 0);
      expect(result.restoredPhotos, 1);
      expect(await targetDb.select(targetDb.findPhotosTable).get(), [photo]);
      expect(
        await targetStore.permanentFile(photo.fileName)!.readAsBytes(),
        _photoBytes,
      );
      final after = await _snapshot(targetDb, targetDir);
      expect(after['photoRows'], rowsBefore['photoRows']);
    },
  );

  test('import unions disjoint local and backup data', () async {
    await _insertSourceData(sourceDb, sourceDir);
    await targetDb
        .into(targetDb.speciesTable)
        .insert(SpeciesEntry(id: 'local', name: 'Local', nameKey: 'local'));
    await targetDb
        .into(targetDb.findsTable)
        .insert(
          FindEntry(
            id: 'local-find',
            speciesId: 'local',
            spotId: null,
            latitude: null,
            longitude: null,
            quantity: 1,
            uncertain: false,
            foundAt: DateTime.utc(2025, 1, 1),
            createdAt: DateTime.utc(2025, 1, 1),
          ),
        );
    await targetDb
        .into(targetDb.catalogFavoritesTable)
        .insert(CatalogFavoriteEntry(speciesId: 'local'));
    final bytes = await sourceBackup.createBackup();

    await targetBackup.restoreBackup(bytes);

    expect(
      (await targetDb.select(targetDb.findsTable).get())
          .map((row) => row.id)
          .toSet(),
      {'local-find', 'find-1', 'find-2'},
    );
    expect(
      (await targetDb.select(targetDb.catalogFavoritesTable).get())
          .map((row) => row.speciesId)
          .toSet(),
      {'local', 'cepe', 'retired-species'},
    );
    expect(
      (await targetDb.select(targetDb.speciesTable).get())
          .map((row) => row.id)
          .toSet(),
      {'local', 'cepe', 'girolle'},
    );
    expect(
      await targetDb.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
  });

  test('an invalid file leaves existing data untouched', () async {
    await _insertSourceData(targetDb, targetDir);
    final before = await _snapshot(targetDb, targetDir);

    await expectLater(
      targetBackup.restoreBackup(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<BackupFormatException>()),
    );

    expect(await _snapshot(targetDb, targetDir), before);
  });

  test('a database failure rolls back rows and newly written photos', () async {
    await _insertSourceData(sourceDb, sourceDir);
    final bytes = await sourceBackup.createBackup();
    await targetDb.customStatement(
      'CREATE TRIGGER reject_finds BEFORE INSERT ON finds_table '
      'BEGIN SELECT RAISE(FAIL, \'rejected\'); END',
    );
    final before = await _snapshot(targetDb, targetDir);

    await expectLater(targetBackup.restoreBackup(bytes), throwsA(anything));

    expect(await _snapshot(targetDb, targetDir), before);
  });

  test('an empty backup can be restored', () async {
    final bytes = await sourceBackup.createBackup();

    final result = await targetBackup.restoreBackup(bytes);

    expect(result.added, 0);
    expect(result.duplicates, 0);
    expect(await _snapshot(targetDb, targetDir), {
      'species': [],
      'spots': [],
      'parts': [],
      'vertices': [],
      'finds': [],
      'photoRows': [],
      'favorites': [],
      'photos': {},
    });
  });

  test('case-variant photo names never share one physical file', () async {
    await _insertSourceData(sourceDb, sourceDir);
    final firstBytes = await sourceBackup.createBackup();
    await (sourceDb.update(
      sourceDb.findPhotosTable,
    )..where((row) => row.id.equals('photo-1'))).write(
      const FindPhotosTableCompanion(
        findId: Value('find-2'),
        fileName: Value('source.JPG'),
      ),
    );
    final originalPhoto = File(p.join(sourceDir.path, 'photos', 'source.jpg'));
    final photoBytes = await originalPhoto.readAsBytes();
    await originalPhoto.delete();
    await File(p.join(sourceDir.path, 'photos', 'source.JPG'))
        .writeAsBytes(photoBytes);
    final secondBytes = await sourceBackup.createBackup();

    await targetBackup.restoreBackup(firstBytes);
    await targetBackup.restoreBackup(secondBytes);

    final photos = await targetDb.select(targetDb.findPhotosTable).get();
    expect(photos, hasLength(2));
    expect(
      photos.map((row) => row.fileName.toLowerCase()).toSet(),
      hasLength(2),
    );
    expect(photos.map((row) => row.findId).toSet(), {'find-1', 'find-2'});
    final before = await _snapshot(targetDb, targetDir);
    final result = await targetBackup.restoreBackup(secondBytes);
    expect(result.added, 0);
    expect(await _snapshot(targetDb, targetDir), before);
  });

  test('concurrent restores are serialized across service instances', () async {
    await _insertSourceData(sourceDb, sourceDir);
    final bytes = await sourceBackup.createBackup();
    final anotherTargetBackup = BackupService(targetDb, targetStore, targetDir);

    final results = await Future.wait([
      targetBackup.restoreBackup(bytes),
      anotherTargetBackup.restoreBackup(bytes),
    ]);

    expect(results[0].added, greaterThan(0));
    expect(results[1].added, 0);
    expect(await targetDb.select(targetDb.findsTable).get(), hasLength(2));
    expect(await targetDb.select(targetDb.findPhotosTable).get(), hasLength(1));
    expect(
      await targetDb.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
  });

  test('import does not adopt an unreferenced photo file', () async {
    await _insertSourceData(sourceDb, sourceDir);
    final bytes = await sourceBackup.createBackup();
    final templateDb = openTestDatabase();
    final templateDir = Directory.systemTemp.createTempSync(
      'shrooom-backup-template',
    );
    try {
      await BackupService(
        templateDb,
        PhotoStore(templateDir),
        templateDir,
      ).restoreBackup(bytes);
      final templatePhoto = await templateDb
          .select(templateDb.findPhotosTable)
          .getSingle();
      final orphan = File(
        p.join(targetDir.path, 'photos', templatePhoto.fileName),
      );
      await orphan.parent.create(recursive: true);
      await orphan.writeAsBytes(_photoBytes);

      await targetBackup.restoreBackup(bytes);

      final imported = await targetDb
          .select(targetDb.findPhotosTable)
          .getSingle();
      expect(imported.fileName, isNot(orphan.uri.pathSegments.last));
      expect(await orphan.readAsBytes(), _photoBytes);
      expect(
        await targetStore.permanentFile(imported.fileName)!.readAsBytes(),
        _photoBytes,
      );
    } finally {
      await templateDb.close();
      await templateDir.delete(recursive: true);
    }
  });

  test(
    'distinct database connections cannot delete committed photos',
    () async {
      await _insertSourceData(sourceDb, sourceDir);
      final bytes = await sourceBackup.createBackup();
      final sharedDir = Directory(p.join(targetDir.path, 'shared'));
      await sharedDir.create();
      final databaseFile = File(p.join(sharedDir.path, 'shrooom.sqlite'));
      final firstDb = AppDatabase.forTesting(
        DatabaseConnection(
          NativeDatabase(databaseFile),
          closeStreamsSynchronously: true,
        ),
      );
      final secondDb = AppDatabase.forTesting(
        DatabaseConnection(
          NativeDatabase(databaseFile),
          closeStreamsSynchronously: true,
        ),
      );
      final sharedStore = PhotoStore(sharedDir);
      final firstService = BackupService(firstDb, sharedStore, sharedDir);
      final secondService = BackupService(secondDb, sharedStore, sharedDir);

      try {
        Future<BackupImportResult?> attempt(BackupService service) async {
          try {
            return await service.restoreBackup(bytes);
          } catch (_) {
            return null;
          }
        }

        final results = await Future.wait([
          attempt(firstService),
          attempt(secondService),
        ]);

        expect(results.whereType<BackupImportResult>(), isNotEmpty);
        final photos = await firstDb.select(firstDb.findPhotosTable).get();
        expect(await firstDb.select(firstDb.findsTable).get(), hasLength(2));
        expect(photos, hasLength(1));
        for (final photo in photos) {
          expect(
            await sharedStore.permanentFile(photo.fileName)?.readAsBytes(),
            _photoBytes,
          );
        }
        expect(
          await firstDb.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );

        final retry = await firstService.restoreBackup(bytes);
        expect(retry.added, 0);
        expect(
          await firstDb.select(firstDb.findPhotosTable).get(),
          hasLength(1),
        );
      } finally {
        await firstDb.close();
        await secondDb.close();
      }
    },
  );

  test('the codec refuses internally inconsistent data', () {
    final data = BackupData(
      species: [],
      spots: [],
      parts: [],
      vertices: [],
      finds: [
        FindEntry(
          id: 'orphan-find',
          speciesId: 'missing-species',
          spotId: null,
          latitude: null,
          longitude: null,
          quantity: null,
          uncertain: false,
          foundAt: DateTime.utc(2026, 1, 1),
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      ],
      photos: [],
      favorites: [],
    );

    expect(
      () => const BackupCodec().encode(data, databaseVersion: 4),
      throwsA(isA<BackupFormatException>()),
    );
  });
}
