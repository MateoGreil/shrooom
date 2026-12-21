import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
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

import 'support/catalog_fixtures.dart';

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
    'catalogue slug reuses the existing species even if its name changes',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final speciesRepo = SpeciesRepository(db);
      final dir = await Directory.systemTemp.createTemp('shrooom-species-id');
      addTearDown(() => dir.delete(recursive: true));
      final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);

      final original = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final find = await findRepo.save(
        FindDraft(speciesId: original.id, foundAt: DateTime(2026, 10, 1)),
      );
      final updated = await speciesRepo.rememberCatalogSpecies(
        testCatalogSpecies(fixtureCepe.id, fixtureCepe.scientificName, 'Cèpe'),
      );

      expect(original.id, fixtureCepe.id);
      expect(updated.id, original.id);
      expect(await speciesRepo.watchAll().first, [updated]);
      final details = await findRepo.watchAll().first;
      expect(details.single.find.id, find.id);
      expect(details.single.species.id, fixtureCepe.id);
      expect(details.single.species.name, 'Cèpe');
    },
  );

  test(
    'catalogue entries with the same display name keep distinct slugs',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final repo = SpeciesRepository(db);
      final a = testCatalogSpecies('boletus-edulis', 'Boletus edulis', 'Cèpe');
      final b = testCatalogSpecies('boletus-aereus', 'Boletus aereus', 'Cèpe');

      await repo.rememberCatalogSpecies(a);
      await repo.rememberCatalogSpecies(b);

      final stored = await repo.watchAll().first;
      expect(
        stored.map((species) => species.id),
        unorderedEquals([a.id, b.id]),
      );
      expect(stored.map((species) => species.name), ['Cèpe', 'Cèpe']);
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
    final findRepo = FindRepository(
      db,
      PhotoStore(tmpDir),
      SpeciesRepository(db),
    );

    final spot = await spotRepo.upsert(
      const SpotCircle(GeoPoint(48.400, 2.350), 300),
      name: 'Zone cèpes',
    );
    final species = await speciesRepo.rememberCatalogSpecies(fixtureCepe);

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
      final repo = FindRepository(db, store, SpeciesRepository(db));

      final species = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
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

  test('spots : upsert n\'émet un état intermédiaire et supprime les spots orphelins', () async {
    final db = newDb();
    final dir = Directory.systemTemp.createTempSync('shrooom_orphan');
    final speciesRepo = SpeciesRepository(db);
    final spotRepo = SpotRepository(db);
    final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
    final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);

    final emissions = <List<SpotWithParts>>[];
    final sub = spotRepo.watchAll().listen(emissions.add);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final spot = await spotRepo.upsert(
      SpotCircle(const GeoPoint(48.40, 2.70), 80),
    );
    final find = await findRepo.save(
      FindDraft(
        speciesId: girolle.id,
        spotId: spot.spot.id,
        latitude: 48.40,
        longitude: 2.70,
        quantity: 1,
        uncertain: false,
        foundAt: DateTime(2026, 10, 14, 9),
        photos: const [],
      ),
    );

    await findRepo.delete(find.id);
    final girolleAgain = await speciesRepo.rememberCatalogSpecies(
      fixtureGirolle,
    );
    final remaining = await spotRepo.watchAll().first;
    expect(
      remaining,
      isEmpty,
      reason: 'le spot sans trouvaille doit disparaître',
    );
    final shapesAfterUpsert = emissions.where((e) => e.isNotEmpty).toList();
    final totalParts = shapesAfterUpsert.fold<int>(
      0,
      (sum, e) => sum + e.fold<int>(0, (n, s) => n + s.parts.length),
    );
    expect(totalParts, greaterThan(0));
    expect(
      shapesAfterUpsert.last.single.parts.length,
      1,
      reason: 'l\'état final après upsert est une seule partie simplifiée',
    );

    await findRepo.save(
      FindDraft(
        speciesId: girolleAgain.id,
        spotId: null,
        latitude: null,
        longitude: null,
        quantity: 1,
        uncertain: false,
        foundAt: DateTime(2026, 10, 14, 9),
        photos: const [],
      ),
    );
    final cleared = await findRepo.save(
      FindDraft(
        speciesId: girolleAgain.id,
        spotId: null,
        latitude: 48.40,
        longitude: 2.70,
        quantity: 1,
        uncertain: false,
        foundAt: DateTime(2026, 10, 14, 9),
        photos: const [],
      ),
    );
    final attached = await spotRepo.upsert(
      SpotCircle(const GeoPoint(48.40, 2.70), 80),
    );
    await findRepo.updateLocation(
      cleared.id,
      latitude: 48.40,
      longitude: 2.70,
      spotId: attached.spot.id,
    );
    expect((await spotRepo.watchAll().first), hasLength(1));
    await findRepo.clearLocation(cleared.id);
    expect(await spotRepo.watchAll().first, isEmpty);

    await sub.cancel();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('réassignation d\'espèce : une seule trouvaille change, l\'espèce orpheline est supprimée', () async {
    final db = newDb();
    final dir = Directory.systemTemp.createTempSync('shrooom_reassign');
    final speciesRepo = SpeciesRepository(db);
    final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
    final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);

    final a = await findRepo.save(
      FindDraft(
        speciesId: girolle.id,
        spotId: null,
        latitude: null,
        longitude: null,
        quantity: 1,
        uncertain: false,
        foundAt: DateTime(2026, 10, 14, 9),
        photos: const [],
      ),
    );
    final b = await findRepo.save(
      FindDraft(
        speciesId: girolle.id,
        spotId: null,
        latitude: null,
        longitude: null,
        quantity: 1,
        uncertain: false,
        foundAt: DateTime(2026, 10, 14, 10),
        photos: const [],
      ),
    );

    await findRepo.reassignSpecies(a.id, fixtureChanterelle);
    final all = await findRepo.watchAll().first;
    final byId = {for (final f in all) f.find.id: f};
    expect(byId[a.id]!.species.id, fixtureChanterelle.id);
    expect(byId[b.id]!.species.id, girolle.id);
    final species = await db.select(db.speciesTable).get();
    expect(
      species.map((s) => s.id),
      unorderedEquals([fixtureGirolle.id, fixtureChanterelle.id]),
    );

    await findRepo.reassignSpecies(b.id, fixtureChanterelle);
    final after = await db.select(db.speciesTable).get();
    expect(after.map((s) => s.id), [fixtureChanterelle.id]);
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('modification : la date d\'une trouvaille peut être changée', () async {
    final db = newDb();
    final dir = Directory.systemTemp.createTempSync('shrooom_update_date');
    final speciesRepo = SpeciesRepository(db);
    final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
    final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
    final saved = await findRepo.save(
      FindDraft(
        speciesId: cepe.id,
        quantity: 1,
        uncertain: false,
        foundAt: DateTime(2026, 10, 14, 9, 30),
        photos: const [],
      ),
    );

    await findRepo.update(saved.id, foundAt: DateTime(2026, 10, 5, 18, 0));
    final rows = await findRepo.watchAll().first;
    expect(rows.single.find.foundAt, DateTime(2026, 10, 5, 18, 0));

    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('quantité : +1 atomique et plancher à 1', () async {
    final db = newDb();
    final dir = Directory.systemTemp.createTempSync('shrooom_qty');
    final speciesRepo = SpeciesRepository(db);
    final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
    final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
    final find = await findRepo.save(
      FindDraft(
        speciesId: girolle.id,
        spotId: null,
        latitude: null,
        longitude: null,
        quantity: 1,
        uncertain: false,
        foundAt: DateTime(2026, 10, 14, 9),
        photos: const [],
      ),
    );
    await findRepo.incrementQuantity(find.id);
    await findRepo.incrementQuantity(find.id, delta: -5);
    final row = await (db.select(
      db.findsTable,
    )..where((t) => t.id.equals(find.id))).getSingle();
    expect(row.quantity, 1);
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test(
    'centre du libellé : boîte englobante de toutes les parties du spot',
    () {
      const metersPerDegree = 111320;
      final lat = 37.42243458;
      final lng = -122.08671384;
      final circle = SpotCircle(GeoPoint(lat, lng), 176.46);
      final area = SpotArea([
        GeoPoint(lat + 215 / metersPerDegree, lng + 0.0022),
        GeoPoint(lat + 60 / metersPerDegree, lng + 0.0035),
        GeoPoint(lat - 183 / metersPerDegree, lng + 0.0002),
        GeoPoint(lat + 220 / metersPerDegree, lng + 0.0002),
      ]);

      final center = boundingBoxCenter([circle, area]);
      final circleOnly = boundingBoxCenter([circle]);

      expect(center.latitude, greaterThan(lat - 183 / metersPerDegree));
      expect(center.latitude, lessThan(lat + 220 / metersPerDegree));
      expect(center.longitude, greaterThan(lng));
      expect(center.longitude, lessThan(lng + 0.0035));
      expect(
        center.longitude - circleOnly.longitude,
        greaterThan(0.0005),
        reason: 'le libellé se décale vers la zone, il n\'est pas au centre du cercle',
      );
      final reversed = boundingBoxCenter([area, circle]);
      expect(reversed.latitude, center.latitude);
      expect(reversed.longitude, center.longitude);
    },
  );

  test(
    'spots : supprimer un spot détache les récoltes et cascade les parties',
    () async {
      final db = newDb();
      final dir = Directory.systemTemp.createTempSync('shrooom_spot_delete');
      final speciesRepo = SpeciesRepository(db);
      final spotRepo = SpotRepository(db);
      final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);

      final spot = await spotRepo.upsert(
        const SpotCircle(GeoPoint(48.4, 2.7), 80),
      );
      final area = await spotRepo.upsert(
        SpotArea(const [
          GeoPoint(48.4, 2.7),
          GeoPoint(48.4, 2.701),
          GeoPoint(48.399, 2.701),
        ]),
      );
      expect(
        area.spot.id,
        spot.spot.id,
        reason: 'les parties se chevauchent : un seul spot',
      );
      final find = await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          spotId: spot.spot.id,
          latitude: 48.4,
          longitude: 2.7,
          quantity: 2,
          uncertain: false,
          foundAt: DateTime(2026, 10, 14, 9),
          photos: const [],
        ),
      );

      await spotRepo.delete(spot.spot.id);

      expect(await spotRepo.watchAll().first, isEmpty);
      final parts = await db.select(db.spotPartsTable).get();
      final vertices = await db.select(db.spotPartVerticesTable).get();
      expect(parts, isEmpty, reason: 'les parties sont supprimées en cascade');
      expect(
        vertices,
        isEmpty,
        reason: 'les sommets sont supprimés en cascade',
      );
      final rows = await findRepo.watchAll().first;
      expect(rows, hasLength(1));
      expect(rows.first.find.id, find.id);
      expect(rows.first.find.spotId, isNull, reason: 'la récolte est détachée');
      expect(
        rows.first.find.latitude,
        48.4,
        reason: 'la position est conservée',
      );
      expect(
        rows.first.find.longitude,
        2.7,
        reason: 'la position est conservée',
      );

      await db.close();
      dir.deleteSync(recursive: true);
    },
  );

  test('spots : renommage normalise le nom (vide → null)', () async {
    final db = newDb();
    final spotRepo = SpotRepository(db);
    final spot = await spotRepo.upsert(
      const SpotCircle(GeoPoint(48.4, 2.7), 80),
    );

    await spotRepo.rename(spot.spot.id, '  Zone du vieux chêne  ');
    var rows = await spotRepo.watchAll().first;
    expect(rows.single.spot.name, 'Zone du vieux chêne');

    await spotRepo.rename(spot.spot.id, '   ');
    rows = await spotRepo.watchAll().first;
    expect(rows.single.spot.name, isNull, reason: 'un nom vide efface le nom');

    await db.close();
  });

  test('spots : remplacer la forme garde le spot, fusionne un voisin chevauché et simplifie', () async {
    final db = newDb();
    final spotRepo = SpotRepository(db);
    final speciesRepo = SpeciesRepository(db);
    final dir = Directory.systemTemp.createTempSync('shrooom_replace');
    addTearDown(() => dir.deleteSync(recursive: true));
    final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
    final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);

    final spotA = await spotRepo.upsert(
      const SpotCircle(GeoPoint(48.4, 2.35), 300),
      name: 'Zone cèpes',
    );
    await findRepo.save(
      FindDraft(
        speciesId: girolle.id,
        spotId: spotA.spot.id,
        latitude: 48.4,
        longitude: 2.35,
        foundAt: DateTime(2026, 10, 14, 9),
      ),
    );
    final spotB = await spotRepo.upsert(
      const SpotPoint(GeoPoint(48.42, 2.35)),
      name: 'Sous le hêtre',
    );
    await findRepo.save(
      FindDraft(
        speciesId: girolle.id,
        spotId: spotB.spot.id,
        latitude: 48.42,
        longitude: 2.35,
        foundAt: DateTime(2026, 10, 15, 9),
      ),
    );

    await spotRepo.replaceGeometry(
      spotA.spot.id,
      const SpotPoint(GeoPoint(48.4, 2.35)),
    );
    var rows = await spotRepo.watchAll().first;
    final reshaped = rows.singleWhere((s) => s.spot.id == spotA.spot.id);
    expect(rows, hasLength(2), reason: 'le point ne touche pas le spot B');
    expect(reshaped.spot.name, 'Zone cèpes');
    expect(reshaped.parts.single.geometry, isA<SpotPoint>());
    expect(
      (await findRepo.watchAll().first).map((f) => f.find.spotId),
      unorderedEquals([spotA.spot.id, spotB.spot.id]),
      reason: 'les récoltes restent rattachées à leur spot',
    );

    await spotRepo.replaceGeometry(
      spotA.spot.id,
      const SpotArea([
        GeoPoint(48.39, 2.34),
        GeoPoint(48.39, 2.36),
        GeoPoint(48.43, 2.36),
        GeoPoint(48.43, 2.34),
      ]),
    );
    rows = await spotRepo.watchAll().first;
    expect(rows, hasLength(1), reason: 'le spot B chevauché est fusionné');
    expect(rows.single.spot.id, spotA.spot.id);
    expect(rows.single.spot.name, 'Zone cèpes');
    expect(
      rows.single.parts.single.geometry,
      isA<SpotArea>(),
      reason: 'le point de B, recouvert par la zone, est simplifié',
    );
    final finds = await findRepo.watchAll().first;
    expect(
      finds.map((f) => f.find.spotId),
      everyElement(spotA.spot.id),
      reason: 'les récoltes de B passent sous le spot modifié',
    );
    await db.close();
  });

  test(
    'spots : un spot sans nom qui en absorbe un nommé hérite de son nom',
    () async {
      final db = newDb();
      final spotRepo = SpotRepository(db);

      final anonymous = await spotRepo.upsert(
        const SpotCircle(GeoPoint(48.4, 2.35), 80),
      );
      await spotRepo.upsert(
        const SpotPoint(GeoPoint(48.5, 2.35)),
        name: 'Sous le hêtre',
      );

      await spotRepo.replaceGeometry(
        anonymous.spot.id,
        const SpotArea([
          GeoPoint(48.39, 2.34),
          GeoPoint(48.39, 2.36),
          GeoPoint(48.51, 2.36),
          GeoPoint(48.51, 2.34),
        ]),
      );

      final rows = await spotRepo.watchAll().first;
      expect(rows.single.spot.id, anonymous.spot.id);
      expect(rows.single.spot.name, 'Sous le hêtre');
      await db.close();
    },
  );

  test('spots : remplacer la forme d\'un spot disparu crée un spot avec cette forme', () async {
    final db = newDb();
    final spotRepo = SpotRepository(db);

    await spotRepo.replaceGeometry(
      'gone',
      const SpotPoint(GeoPoint(48.4, 2.35)),
    );

    final rows = await spotRepo.watchAll().first;
    expect(rows.single.spot.id, isNot('gone'));
    expect(rows.single.parts.single.geometry, isA<SpotPoint>());
    await db.close();
  });

  test('spots : recréer un spot disparu conserve son espèce', () async {
    final db = newDb();
    addTearDown(db.close);
    final speciesRepo = SpeciesRepository(db);
    final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
    final spotRepo = SpotRepository(db);

    await spotRepo.replaceGeometry(
      'gone',
      const SpotPoint(GeoPoint(48.4, 2.35)),
      speciesId: cepe.id,
    );

    final rows = await spotRepo.watchAll().first;
    expect(rows.single.spot.id, isNot('gone'));
    expect(rows.single.spot.speciesId, cepe.id);
  });

  test(
    'spots : une espèce par spot et fusion limitée à la même espèce',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final speciesRepo = SpeciesRepository(db);
      final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      final repo = SpotRepository(db);
      const geometry = SpotCircle(GeoPoint(48.4, 2.7), 300);

      final cepeSpot = await repo.upsert(
        geometry,
        speciesId: cepe.id,
        name: 'Zone cèpes',
      );
      final girolleSpot = await repo.upsert(
        geometry,
        speciesId: girolle.id,
        name: 'Zone girolles',
      );

      expect(girolleSpot.spot.id, isNot(cepeSpot.spot.id));
      final merged = await repo.upsert(
        const SpotCircle(GeoPoint(48.4005, 2.7005), 300),
        speciesId: cepe.id,
      );
      expect(merged.spot.id, cepeSpot.spot.id);
      final spots = await repo.watchAll().first;
      expect(spots, hasLength(2));
      expect(
        spots.singleWhere((spot) => spot.spot.id == girolleSpot.spot.id).parts,
        hasLength(1),
      );
      final containing = await repo.spotContainingPoint(
        48.4,
        2.7,
        speciesId: girolle.id,
      );
      expect(containing?.spot.id, girolleSpot.spot.id);
    },
  );

  test(
    'récolte : un ancien spot vide est revendiqué sans fusion inter-espèces',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final dir = Directory.systemTemp.createTempSync('shrooom_claim_spot');
      addTearDown(() => dir.deleteSync(recursive: true));
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
      final spotRepo = SpotRepository(db);
      const geometry = SpotCircle(GeoPoint(48.4, 2.7), 80);
      final legacy = await spotRepo.upsert(geometry, name: 'Sous le chêne');

      final cepeFind = await findRepo.saveWithSpot(
        fixtureCepe,
        geometry,
        (speciesId, spotId) => FindDraft(
          speciesId: speciesId,
          spotId: spotId,
          foundAt: DateTime(2026, 10, 14, 9),
        ),
      );

      expect(cepeFind.spotId, legacy.spot.id);
      var spots = await spotRepo.watchAll().first;
      expect(spots, hasLength(1));
      expect(spots.single.spot.id, legacy.spot.id);
      expect(spots.single.spot.speciesId, fixtureCepe.id);

      final girolleFind = await findRepo.saveWithSpot(
        fixtureGirolle,
        geometry,
        (speciesId, spotId) => FindDraft(
          speciesId: speciesId,
          spotId: spotId,
          foundAt: DateTime(2026, 10, 14, 10),
        ),
      );

      expect(girolleFind.spotId, isNot(legacy.spot.id));
      spots = await spotRepo.watchAll().first;
      expect(spots, hasLength(2));
      expect(
        spots.map((spot) => spot.spot.speciesId),
        unorderedEquals([fixtureCepe.id, fixtureGirolle.id]),
      );
    },
  );

  test(
    'récoltes : un spot accepte plusieurs récoltes de son espèce seulement',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final dir = Directory.systemTemp.createTempSync('shrooom_spot_species');
      addTearDown(() => dir.deleteSync(recursive: true));
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
      final spotRepo = SpotRepository(db);
      final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      final spot = await spotRepo.upsert(
        const SpotCircle(GeoPoint(48.4, 2.7), 80),
      );
      final otherSpot = await spotRepo.upsert(
        const SpotPoint(GeoPoint(49.4, 3.7)),
        speciesId: girolle.id,
      );

      final first = await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          spotId: spot.spot.id,
          foundAt: DateTime(2026, 10, 14, 9),
        ),
      );
      await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          spotId: spot.spot.id,
          foundAt: DateTime(2026, 10, 14, 10),
        ),
      );

      expect(await findRepo.watchBySpot(spot.spot.id).first, hasLength(2));
      final storedSpot = await (db.select(
        db.spotsTable,
      )..where((row) => row.id.equals(spot.spot.id))).getSingle();
      expect(storedSpot.speciesId, cepe.id);
      await expectLater(
        findRepo.save(
          FindDraft(
            speciesId: girolle.id,
            spotId: spot.spot.id,
            foundAt: DateTime(2026, 10, 14, 11),
          ),
        ),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        findRepo.attachToSpot(first.id, otherSpot.spot.id),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        findRepo.updateLocation(
          first.id,
          latitude: 49.4,
          longitude: 3.7,
          spotId: otherSpot.spot.id,
        ),
        throwsA(isA<StateError>()),
      );
      final unchanged = await (db.select(
        db.findsTable,
      )..where((row) => row.id.equals(first.id))).getSingle();
      expect(unchanged.spotId, spot.spot.id);
      expect(unchanged.speciesId, cepe.id);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    },
  );

  test(
    'récolte : revendiquer un spot vide absorbe les récoltes de même espèce',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final dir = Directory.systemTemp.createTempSync(
        'shrooom_claim_and_merge',
      );
      addTearDown(() => dir.deleteSync(recursive: true));
      final speciesRepo = SpeciesRepository(db);
      final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
      final spotRepo = SpotRepository(db);
      final existing = await spotRepo.upsert(
        const SpotCircle(GeoPoint(48.4, 2.7), 80),
        speciesId: cepe.id,
      );
      final existingFind = await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          spotId: existing.spot.id,
          foundAt: DateTime(2026, 10, 14, 9),
        ),
      );
      final legacy = await spotRepo.upsert(
        const SpotCircle(GeoPoint(48.4005, 2.7005), 80),
        name: 'Ancien spot',
      );

      final saved = await findRepo.saveWithSpot(
        fixtureCepe,
        const SpotCircle(GeoPoint(48.4002, 2.7002), 80),
        (speciesId, spotId) => FindDraft(
          speciesId: speciesId,
          spotId: spotId,
          foundAt: DateTime(2026, 10, 14, 10),
        ),
      );

      expect(saved.spotId, legacy.spot.id);
      final spots = await spotRepo.watchAll().first;
      expect(spots, hasLength(1));
      expect(spots.single.spot.id, legacy.spot.id);
      expect(spots.single.spot.speciesId, cepe.id);
      final finds = await findRepo.watchAll().first;
      expect(finds, hasLength(2));
      expect(
        finds.map((find) => find.find.spotId),
        everyElement(legacy.spot.id),
      );
      expect(finds.any((find) => find.find.id == existingFind.id), isTrue);
    },
  );

  test(
    'base : la contrainte composée refuse une espèce différente du spot',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final speciesRepo = SpeciesRepository(db);
      final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      final spot = await SpotRepository(db)
          .upsert(const SpotPoint(GeoPoint(48.4, 2.7)), speciesId: cepe.id);

      await expectLater(
        db
            .into(db.findsTable)
            .insert(
              FindsTableCompanion.insert(
                id: 'invalid-find',
                speciesId: girolle.id,
                spotId: Value(spot.spot.id),
                foundAt: DateTime(2026, 10, 14),
              ),
            ),
        throwsA(
          predicate(
            (error) =>
                error.toString().contains('FOREIGN KEY constraint failed'),
          ),
        ),
      );
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    },
  );

  test(
    'réassignation : le spot seul suit et une récolte partagée est détachée',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final dir = Directory.systemTemp.createTempSync('shrooom_reassign_spot');
      addTearDown(() => dir.deleteSync(recursive: true));
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
      final spotRepo = SpotRepository(db);
      var cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final singleSpot = await spotRepo.upsert(
        const SpotPoint(GeoPoint(48.4, 2.7)),
        speciesId: cepe.id,
      );
      final singleFind = await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          spotId: singleSpot.spot.id,
          foundAt: DateTime(2026, 10, 14, 9),
        ),
      );

      await findRepo.reassignSpecies(singleFind.id, fixtureGirolle);

      final updatedSingle = await (db.select(
        db.findsTable,
      )..where((row) => row.id.equals(singleFind.id))).getSingle();
      final updatedSpot = await (db.select(
        db.spotsTable,
      )..where((row) => row.id.equals(singleSpot.spot.id))).getSingle();
      expect(updatedSingle.speciesId, fixtureGirolle.id);
      expect(updatedSingle.spotId, singleSpot.spot.id);
      expect(updatedSpot.speciesId, fixtureGirolle.id);

      cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final sharedSpot = await spotRepo.upsert(
        const SpotPoint(GeoPoint(49.4, 3.7)),
        speciesId: cepe.id,
      );
      final edited = await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          spotId: sharedSpot.spot.id,
          foundAt: DateTime(2026, 10, 14, 10),
        ),
      );
      final other = await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          spotId: sharedSpot.spot.id,
          foundAt: DateTime(2026, 10, 14, 11),
        ),
      );

      await findRepo.reassignSpecies(edited.id, fixtureChanterelle);

      final finds = await db.select(db.findsTable).get();
      final editedRow = finds.singleWhere((find) => find.id == edited.id);
      final otherRow = finds.singleWhere((find) => find.id == other.id);
      final sharedRow = await (db.select(
        db.spotsTable,
      )..where((row) => row.id.equals(sharedSpot.spot.id))).getSingle();
      expect(editedRow.speciesId, fixtureChanterelle.id);
      expect(editedRow.spotId, isNull);
      expect(editedRow.latitude, 49.4);
      expect(editedRow.longitude, 3.7);
      expect(otherRow.speciesId, cepe.id);
      expect(otherRow.spotId, sharedSpot.spot.id);
      expect(sharedRow.speciesId, cepe.id);
    },
  );

  test(
    'lieu : une nouvelle géométrie ne fusionne pas avec une autre espèce',
    () async {
      final db = newDb();
      addTearDown(db.close);
      final dir = Directory.systemTemp.createTempSync(
        'shrooom_location_species',
      );
      addTearDown(() => dir.deleteSync(recursive: true));
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, PhotoStore(dir), speciesRepo);
      final spotRepo = SpotRepository(db);
      final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      const geometry = SpotCircle(GeoPoint(48.4, 2.7), 80);
      final girolleSpot = await spotRepo.upsert(
        geometry,
        speciesId: girolle.id,
      );
      await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          spotId: girolleSpot.spot.id,
          foundAt: DateTime(2026, 10, 14, 9),
        ),
      );
      final cepeFind = await findRepo.save(
        FindDraft(speciesId: cepe.id, foundAt: DateTime(2026, 10, 14, 10)),
      );

      await findRepo.updateLocationWithGeometry(cepeFind.id, geometry);

      final spots = await spotRepo.watchAll().first;
      expect(spots, hasLength(2));
      expect(
        spots.map((spot) => spot.spot.speciesId),
        unorderedEquals([cepe.id, girolle.id]),
      );
      final updated = await (db.select(
        db.findsTable,
      )..where((row) => row.id.equals(cepeFind.id))).getSingle();
      final cepeSpot = spots.singleWhere(
        (spot) => spot.spot.speciesId == cepe.id,
      );
      expect(updated.spotId, cepeSpot.spot.id);
      expect(updated.spotId, isNot(girolleSpot.spot.id));
    },
  );

  test('recouvrement : une zone concave ne couvre pas une zone qui traverse son échancrure', () {
    final u = [
      const GeoPoint(48.400, 2.700),
      const GeoPoint(48.402, 2.700),
      const GeoPoint(48.402, 2.704),
      const GeoPoint(48.400, 2.704),
      const GeoPoint(48.400, 2.703),
      const GeoPoint(48.401, 2.703),
      const GeoPoint(48.401, 2.701),
      const GeoPoint(48.400, 2.701),
    ];
    final bar = [
      const GeoPoint(48.4005, 2.7005),
      const GeoPoint(48.4015, 2.7005),
      const GeoPoint(48.4015, 2.7035),
      const GeoPoint(48.4005, 2.7035),
    ];
    final inside = [
      const GeoPoint(48.4012, 2.7002),
      const GeoPoint(48.4018, 2.7002),
      const GeoPoint(48.4018, 2.7038),
      const GeoPoint(48.4012, 2.7038),
    ];
    expect(geometryCovers(SpotArea(u), SpotArea(bar)), isFalse);
    expect(geometryCovers(SpotArea(u), SpotArea(inside)), isTrue);
  });

  test('distance haversine : ordre de grandeur contrôlé', () {
    final d = distanceMeters(48.40, 2.35, 48.401, 2.351);
    expect(d, greaterThan(70), reason: '~130 m attendu');
    expect(d, lessThan(180));
  });
}
