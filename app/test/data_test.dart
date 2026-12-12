import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/core/geometry/geometry_ops.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/core/utils/geo_utils.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/data/repositories/spot_repository.dart';

AppDatabase newDb() => AppDatabase.forTesting(NativeDatabase.memory());

final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

// ~1 degré de latitude ≈ 111 km : 0.001° ≈ 111 m
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('géométrie pure', () {
    test('point-in-polygon : dedans, dehors, cas de la croix', () {
      final square = [
        const GeoPoint(48.400, 2.350),
        const GeoPoint(48.400, 2.360),
        const GeoPoint(48.410, 2.360),
        const GeoPoint(48.410, 2.350),
      ];
      expect(pointInPolygon(const GeoPoint(48.405, 2.355), square), isTrue);
      expect(pointInPolygon(const GeoPoint(48.420, 2.355), square), isFalse);
      expect(pointInPolygon(const GeoPoint(48.395, 2.345), square), isFalse);
    });

    test('geometryContains : point, cercle, zone', () {
      const point = SpotPoint(GeoPoint(48.400, 2.350));
      const circle = SpotCircle(GeoPoint(48.400, 2.350), 200);
      final area = SpotArea([
        const GeoPoint(48.400, 2.350),
        const GeoPoint(48.400, 2.360),
        const GeoPoint(48.410, 2.360),
        const GeoPoint(48.410, 2.350),
      ]);

      // point : tolérance ~50 m
      expect(geometryContains(point, const GeoPoint(48.4002, 2.3502)), isTrue);
      expect(geometryContains(point, const GeoPoint(48.410, 2.350)), isFalse);
      // cercle
      expect(geometryContains(circle, const GeoPoint(48.4005, 2.3505)), isTrue);
      expect(geometryContains(circle, const GeoPoint(48.410, 2.350)), isFalse);
      // zone
      expect(geometryContains(area, const GeoPoint(48.405, 2.355)), isTrue);
      expect(geometryContains(area, const GeoPoint(48.400, 2.345)), isFalse);
    });

    test('chevauchements : cercle-cercle, cercle-zone, zone-zone', () {
      const c1 = SpotCircle(GeoPoint(48.400, 2.350), 300);
      const c2 = SpotCircle(GeoPoint(48.401, 2.350), 300);
      const c3 = SpotCircle(GeoPoint(48.410, 2.350), 100);
      expect(geometriesOverlap(c1, c2), isTrue);
      expect(geometriesOverlap(c1, c3), isFalse);

      final area = SpotArea([
        const GeoPoint(48.400, 2.350),
        const GeoPoint(48.400, 2.352),
        const GeoPoint(48.402, 2.352),
        const GeoPoint(48.402, 2.350),
      ]);
      expect(geometriesOverlap(c1, area), isTrue);
      expect(geometriesOverlap(c3, area), isFalse);

      final areaFar = SpotArea([
        const GeoPoint(48.410, 2.350),
        const GeoPoint(48.410, 2.352),
        const GeoPoint(48.412, 2.352),
        const GeoPoint(48.412, 2.350),
      ]);
      expect(geometriesOverlap(area, areaFar), isFalse);
    });

    test('recouvrement : zone ⊃ cercle, cercle ⊃ cercle, zone ⊄ cercle', () {
      final bigArea = SpotArea([
        const GeoPoint(48.395, 2.345),
        const GeoPoint(48.395, 2.365),
        const GeoPoint(48.415, 2.365),
        const GeoPoint(48.415, 2.345),
      ]);
      const smallCircle = SpotCircle(GeoPoint(48.400, 2.350), 200);
      const midCircle = SpotCircle(GeoPoint(48.400, 2.350), 500);
      expect(geometryCovers(bigArea, smallCircle), isTrue);
      expect(geometryCovers(bigArea, midCircle), isFalse);
      expect(geometryCovers(midCircle, smallCircle), isTrue);
      expect(geometryCovers(smallCircle, bigArea), isFalse);
    });
  });

  test(
    'espèces : création libre et déduplication insensible à la casse',
    () async {
      final db = newDb();
      final repo = SpeciesRepository(db);

      final a = await repo.getOrCreateByName('Cèpe de Bordeaux');
      final b = await repo.getOrCreateByName('  cèpe de bordeaux ');
      expect(b.id, a.id, reason: 'même nom normalisé → même espèce');

      final c = await repo.getOrCreateByName('Girolle');
      expect(c.id, isNot(a.id));

      final suggestions = await repo.suggest('cèpe').first;
      expect(suggestions.map((s) => s.name), ['Cèpe de Bordeaux']);
      await db.close();
    },
  );

  test(
    'espèces : renommage simple, fusion si le nouveau nom existe déjà',
    () async {
      final db = newDb();
      final speciesRepo = SpeciesRepository(db);
      final tmpDir = await Directory.systemTemp.createTemp('shrooom-rename');
      addTearDown(() async => tmpDir.delete(recursive: true));
      final store = PhotoStore(tmpDir);
      final findRepo = FindRepository(db, store);

      final cepe = await speciesRepo.getOrCreateByName('Cèpe');
      final bolet = await speciesRepo.getOrCreateByName('Bolet');
      await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          quantity: 1,
          foundAt: DateTime(2026, 10, 1),
        ),
      );
      await findRepo.save(
        FindDraft(
          speciesId: bolet.id,
          quantity: 2,
          foundAt: DateTime(2026, 10, 2),
        ),
      );

      final sameId = await speciesRepo.rename(cepe.id, 'Cèpe de Bordeaux');
      expect(
        sameId,
        cepe.id,
        reason: 'nouveau nom libre → même espèce renommée',
      );
      final renamed = await speciesRepo.suggest('Cèpe de Bordeaux').first;
      expect(renamed, hasLength(1));
      expect(renamed.first.name, 'Cèpe de Bordeaux');

      final mergedId = await speciesRepo.rename(cepe.id, 'bolet');
      expect(
        mergedId,
        bolet.id,
        reason: 'cible existante → fusion dans l’espèce existante',
      );
      final all = await findRepo.watchAll().first;
      expect(all, hasLength(2));
      expect(
        all.every((e) => e.species.id == bolet.id),
        isTrue,
        reason: 'les trouvailles suivent la fusion',
      );
      final remaining = await speciesRepo.suggest('Cèpe').first;
      expect(remaining, isEmpty, reason: 'l’ancienne espèce est supprimée');
      await db.close();
    },
  );

  test(
    'spots : création disjointe, fusion au chevauchement, simplification',
    () async {
      final db = newDb();
      final repo = SpotRepository(db);

      // 1. géométrie isolée → nouveau spot
      final spot1 = await repo.upsert(
        const SpotCircle(GeoPoint(48.400, 2.350), 300),
        name: 'Zone cèpes',
      );
      expect(spot1.spot.name, 'Zone cèpes');
      expect(spot1.parts, hasLength(1));

      // 2. trouvaille dans le cercle → même spot
      final containing = await repo.spotContainingPoint(48.4005, 2.3505);
      expect(containing?.spot.id, spot1.spot.id);
      expect(await repo.spotContainingPoint(48.410, 2.350), isNull);

      // 3. cercle chevauchant → fusion dans le même spot, 2 parties
      final merged = await repo.upsert(
        const SpotCircle(GeoPoint(48.401, 2.350), 300),
      );
      expect(merged.spot.id, spot1.spot.id, reason: 'chevauchement → fusion');
      expect(merged.spot.name, 'Zone cèpes', reason: 'le nom est conservé');
      expect(
        merged.parts,
        hasLength(2),
        reason: 'le cercle ajouté devient une partie',
      );

      // 4. zone qui recouvre tout → les 2 cercles sont simplifiés
      final areaCovering = SpotArea([
        const GeoPoint(48.390, 2.340),
        const GeoPoint(48.390, 2.360),
        const GeoPoint(48.415, 2.360),
        const GeoPoint(48.415, 2.340),
      ]);
      final simplified = await repo.upsert(areaCovering);
      expect(simplified.spot.id, spot1.spot.id);
      expect(
        simplified.parts,
        hasLength(1),
        reason: 'les cercles recouverts par la zone disparaissent',
      );
      expect(simplified.parts.first.geometry, isA<SpotArea>());

      // 5. géométrie loin de tout → nouveau spot distinct
      final spot2 = await repo.upsert(const SpotPoint(GeoPoint(47.100, 1.500)));
      expect(spot2.spot.id, isNot(spot1.spot.id));

      final all = await repo.watchAll().first;
      expect(all, hasLength(2));
      await db.close();
    },
  );

  test('spots : le point d\'une trouvaille rattache au bon spot', () async {
    final db = newDb();
    final spotRepo = SpotRepository(db);
    final speciesRepo = SpeciesRepository(db);
    final tmpDir = await Directory.systemTemp.createTemp('shrooom-photos');
    addTearDown(() async => tmpDir.delete(recursive: true));
    final findRepo = FindRepository(db, PhotoStore(tmpDir));

    final spot = await spotRepo.upsert(
      const SpotCircle(GeoPoint(48.400, 2.350), 300),
      name: 'Zone cèpes',
    );
    final species = await speciesRepo.getOrCreateByName('Cèpe de Bordeaux');

    final containing = await spotRepo.spotContainingPoint(48.4005, 2.3505);
    final findId = (await findRepo.save(
      FindDraft(
        speciesId: species.id,
        spotId: containing?.spot.id,
        latitude: 48.4005,
        longitude: 2.3505,
        foundAt: DateTime(2026, 10, 14),
      ),
    )).id;

    final bySpot = await findRepo.watchBySpot(spot.spot.id).first;
    expect(bySpot, hasLength(1));
    expect(bySpot.first.find.id, findId);

    await findRepo.attachToSpot(findId, null);
    final detached = await findRepo.watchBySpot(spot.spot.id).first;
    expect(detached, isEmpty);
    await db.close();
  });

  test(
    'trouvailles : save avec photos, puis watchAll expose espèce + photos',
    () async {
      final db = newDb();
      final tmpDir = await Directory.systemTemp.createTemp('shrooom-photos');
      addTearDown(() async => tmpDir.delete(recursive: true));
      final store = PhotoStore(tmpDir);
      final speciesRepo = SpeciesRepository(db);
      final repo = FindRepository(db, store);

      final species = await speciesRepo.getOrCreateByName('Girolle');
      final file = await store.saveTemporary(tinyPng, fileExtension: 'png');
      final fileName = file.uri.pathSegments.last;
      expect(store.temporaryFile(fileName), isNotNull);

      await repo.save(
        FindDraft(
          speciesId: species.id,
          latitude: 48.40,
          longitude: 2.35,
          quantity: 3,
          uncertain: true,
          foundAt: DateTime(2026, 10, 14, 9, 30),
          photos: [
            DraftPhoto(fileName: fileName, latitude: 48.401, longitude: 2.351),
          ],
        ),
      );

      final all = await repo.watchAll().first;
      expect(all, hasLength(1));
      expect(all.first.species.name, 'Girolle');
      expect(all.first.find.uncertain, isTrue);
      expect(all.first.find.quantity, 3);
      expect(all.first.photos, hasLength(1));
      expect(
        store.permanentFile(all.first.photos.first.fileName),
        isNotNull,
        reason: 'la photo doit être promue du tmp vers le stockage permanent',
      );

      await repo.delete(all.first.find.id);
      final after = await repo.watchAll().first;
      expect(after, isEmpty);
      expect(
        store.permanentFile(all.first.photos.first.fileName),
        isNull,
        reason: 'le fichier photo doit être supprimé avec la trouvaille',
      );
      await db.close();
    },
  );

  test('distance haversine : ordre de grandeur contrôlé', () {
    final d = distanceMeters(48.40, 2.35, 48.401, 2.351);
    expect(d, greaterThan(70), reason: '~130 m attendu');
    expect(d, lessThan(180));
  });
}
