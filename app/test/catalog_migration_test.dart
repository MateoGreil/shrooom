import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart'
    show DatabaseSchemaEntity, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/data/catalog/catalog_favorites_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/data/repositories/spot_repository.dart';

import 'support/catalog_fixtures.dart';

class _HistoricalDatabase extends AppDatabase {
  _HistoricalDatabase(File file, this.schemaVersion)
    : super.forTesting(NativeDatabase(file));

  @override
  final int schemaVersion;

  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    speciesTable,
    spotsTable,
    spotPartsTable,
    spotPartVerticesTable,
    findsTable,
    findPhotosTable,
  ];
}

Future<int> _schemaVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.read<int>('user_version');
}

Future<bool> _hasFavoritesTable(AppDatabase db) async {
  final row = await db
      .customSelect(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' "
        "AND name = 'catalog_favorites_table'",
      )
      .getSingleOrNull();
  return row != null;
}

Future<T> _withDatabase<T>(
  AppDatabase db,
  Future<T> Function(AppDatabase) run,
) async {
  try {
    return await run(db);
  } finally {
    await db.close();
  }
}

Future<String> _temporaryPhoto(PhotoStore store) async {
  final file = await store.saveTemporary(
    Uint8List.fromList([1, 2, 3]),
    fileExtension: 'jpg',
  );
  return file.uri.pathSegments.last;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'v1 upgrade clears legacy finds and photos but preserves named spots',
    () async {
      final directory = await Directory.systemTemp.createTemp('shrooom-v1');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/shrooom.sqlite');
      final store = PhotoStore(directory);
      const namedVertices = [
        GeoPoint(48.4, 2.7),
        GeoPoint(48.401, 2.7),
        GeoPoint(48.4, 2.701),
      ];
      final foundAt = DateTime(2024, 10, 14, 9, 30);

      final legacy = await _withDatabase(_HistoricalDatabase(file, 1), (
        db,
      ) async {
        expect(await _schemaVersion(db), 1);
        expect(await _hasFavoritesTable(db), isFalse);
        const legacyId = 'legacy-random-id';
        await db
            .into(db.speciesTable)
            .insert(
              SpeciesTableCompanion.insert(
                id: legacyId,
                name: 'Champignon inconnu',
                nameKey: 'champignon inconnu',
              ),
            );
        final spotRepo = SpotRepository(db);
        final named = await spotRepo.upsert(
          SpotArea(namedVertices),
          name: 'Sous le chêne',
        );
        final unnamed = await spotRepo.upsert(
          SpotArea(const [
            GeoPoint(48.5, 2.7),
            GeoPoint(48.501, 2.7),
            GeoPoint(48.5, 2.701),
          ]),
        );
        final findRepo = FindRepository(db, store, SpeciesRepository(db));
        final photoName = await _temporaryPhoto(store);
        await findRepo.save(
          FindDraft(
            speciesId: legacyId,
            spotId: named.spot.id,
            foundAt: foundAt,
            photos: [DraftPhoto(fileName: photoName)],
          ),
        );
        await findRepo.save(
          FindDraft(
            speciesId: legacyId,
            spotId: unnamed.spot.id,
            foundAt: foundAt,
          ),
        );
        expect(store.permanentFile(photoName), isNotNull);
        return (
          spot: named.spot,
          part: named.parts.single.entry,
          photoName: photoName,
        );
      });

      final saved = await _withDatabase(
        AppDatabase.forTesting(NativeDatabase(file), photoStore: store),
        (db) async {
          expect(await _schemaVersion(db), 3);
          expect(
            await CatalogFavoritesRepository(db).watchIds().first,
            isEmpty,
          );
          expect(await db.select(db.speciesTable).get(), isEmpty);
          expect(await db.select(db.findsTable).get(), isEmpty);
          expect(await db.select(db.findPhotosTable).get(), isEmpty);
          expect(store.permanentFile(legacy.photoName), isNull);
          expect(await db.select(db.spotsTable).get(), [legacy.spot]);
          expect(await db.select(db.spotPartsTable).get(), [legacy.part]);
          final vertices = await db.select(db.spotPartVerticesTable).get();
          expect(
            vertices.map((vertex) => vertex.partId),
            everyElement(legacy.part.id),
          );
          expect(
            vertices.map((vertex) => (vertex.latitude, vertex.longitude)),
            unorderedEquals(
              namedVertices.map((point) => (point.latitude, point.longitude)),
            ),
          );

          final findRepo = FindRepository(db, store, SpeciesRepository(db));
          final photoName = await _temporaryPhoto(store);
          final find = await findRepo.saveWithSpot(fixtureGirolle, null, (
            speciesId,
            _,
          ) {
            return FindDraft(
              speciesId: speciesId,
              spotId: legacy.spot.id,
              foundAt: foundAt,
              photos: [DraftPhoto(fileName: photoName)],
            );
          });
          return (findId: find.id, photoName: photoName);
        },
      );

      await _withDatabase(
        AppDatabase.forTesting(NativeDatabase(file), photoStore: store),
        (db) async {
          final findRepo = FindRepository(db, store, SpeciesRepository(db));
          final rows = await findRepo.watchAll().first;
          final find = rows.single;
          expect(find.find.id, saved.findId);
          expect(find.species.id, fixtureGirolle.id);
          expect(find.find.spotId, legacy.spot.id);
          expect(find.photos.single.fileName, saved.photoName);
          expect(store.permanentFile(saved.photoName), isNotNull);
        },
      );
    },
  );

  test('v2 upgrade adds favorites without changing harvest data', () async {
    final directory = await Directory.systemTemp.createTemp('shrooom-v2');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/shrooom.sqlite');
    final store = PhotoStore(directory);
    final previous = await _withDatabase(_HistoricalDatabase(file, 2), (
      db,
    ) async {
      expect(await _schemaVersion(db), 2);
      expect(await _hasFavoritesTable(db), isFalse);
      final spot = await SpotRepository(db).upsert(
        SpotArea(const [
          GeoPoint(48.4, 2.7),
          GeoPoint(48.401, 2.7),
          GeoPoint(48.4, 2.701),
        ]),
      );
      final findRepo = FindRepository(db, store, SpeciesRepository(db));
      final photoName = await _temporaryPhoto(store);
      final find = await findRepo.saveWithSpot(
        fixtureGirolle,
        null,
        (speciesId, _) => FindDraft(
          speciesId: speciesId,
          spotId: spot.spot.id,
          foundAt: DateTime(2024, 10, 14, 9, 30),
          quantity: 3,
          photos: [DraftPhoto(fileName: photoName)],
        ),
      );
      return (
        spot: spot.spot,
        part: spot.parts.single.entry,
        vertices: await db.select(db.spotPartVerticesTable).get(),
        species: await db.select(db.speciesTable).getSingle(),
        find: find,
        photo: await db.select(db.findPhotosTable).getSingle(),
      );
    });

    await _withDatabase(
      AppDatabase.forTesting(NativeDatabase(file), photoStore: store),
      (db) async {
        expect(await _schemaVersion(db), 3);
        final favorites = CatalogFavoritesRepository(db);
        expect(await favorites.watchIds().first, isEmpty);
        await favorites.toggle(fixtureCepe.id);
        expect(await favorites.watchIds().first, {fixtureCepe.id});
        expect(await db.select(db.spotsTable).get(), [previous.spot]);
        expect(await db.select(db.spotPartsTable).get(), [previous.part]);
        expect(
          await db.select(db.spotPartVerticesTable).get(),
          unorderedEquals(previous.vertices),
        );
        expect(await db.select(db.speciesTable).get(), [previous.species]);
        expect(await db.select(db.findsTable).get(), [previous.find]);
        expect(await db.select(db.findPhotosTable).get(), [previous.photo]);
        expect(
          await store.permanentFile(previous.photo.fileName)?.readAsBytes(),
          [1, 2, 3],
        );
      },
    );
  });
}
