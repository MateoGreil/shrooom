import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/data/repositories/spot_repository.dart';

import 'support/catalog_fixtures.dart';

class _LegacyDatabase extends AppDatabase {
  _LegacyDatabase(File file) : super.forTesting(NativeDatabase(file));

  @override
  int get schemaVersion => 1;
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

      final legacy = await _withDatabase(_LegacyDatabase(file), (db) async {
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
}
