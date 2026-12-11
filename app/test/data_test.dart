import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/data/repositories/spot_repository.dart';
import 'package:shrooom/core/utils/geo_utils.dart';

AppDatabase newDb() => AppDatabase.forTesting(NativeDatabase.memory());

final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  test('espèces : création libre et déduplication insensible à la casse', () async {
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
  });

  test('trouvailles : save avec photos, puis watchAll expose espèce + photos', () async {
    final db = newDb();
    final tmpDir = await Directory.systemTemp.createTemp('shrooom-photos');
    addTearDown(() async => tmpDir.delete(recursive: true));
    final store = PhotoStore(tmpDir);
    final speciesRepo = SpeciesRepository(db);
    final repo = FindRepository(db, store);

    final species = await speciesRepo.getOrCreateByName('Girolle');
    final file = await store.saveTemporary(
      tinyPng,
      fileExtension: 'png',
    );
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
    expect(store.permanentFile(all.first.photos.first.fileName), isNotNull,
        reason: 'la photo doit être promue du tmp vers le stockage permanent');

    await repo.delete(all.first.find.id);
    final after = await repo.watchAll().first;
    expect(after, isEmpty);
    expect(store.permanentFile(all.first.photos.first.fileName), isNull,
        reason: 'le fichier photo doit être supprimé avec la trouvaille');
    await db.close();
  });

  test('spots : création, nearest dans un rayon, rattachement de trouvailles', () async {
    final db = newDb();
    final spotRepo = SpotRepository(db);
    final speciesRepo = SpeciesRepository(db);
    final tmpDir = await Directory.systemTemp.createTemp('shrooom-photos');
    addTearDown(() async => tmpDir.delete(recursive: true));
    final findRepo = FindRepository(db, PhotoStore(tmpDir));

    final spot = await spotRepo.create(
      name: 'Zone cèpes',
      latitude: 48.400,
      longitude: 2.350,
    );

    final near = await spotRepo.nearest(48.4001, 2.3501);
    expect(near?.id, spot.id, reason: 'quelques mètres → trouvé');

    final far = await spotRepo.nearest(48.42, 2.35);
    expect(far, isNull, reason: 'hors du rayon par défaut → aucun');

    final species = await speciesRepo.getOrCreateByName('Cèpe de Bordeaux');
    final findId = (await findRepo.save(
      FindDraft(
        speciesId: species.id,
        spotId: spot.id,
        latitude: 48.400,
        longitude: 2.350,
        foundAt: DateTime(2026, 10, 14),
      ),
    )).id;

    final bySpot = await findRepo.watchBySpot(spot.id).first;
    expect(bySpot, hasLength(1));
    expect(bySpot.first.find.id, findId);

    await findRepo.attachToSpot(findId, null);
    final detached = await findRepo.watchBySpot(spot.id).first;
    expect(detached, isEmpty);
    await db.close();
  });

  test('distance haversine : ordre de grandeur contrôlé', () {
    final d = distanceMeters(48.40, 2.35, 48.401, 2.351);
    expect(d, greaterThan(70), reason: '~130 m attendu');
    expect(d, lessThan(180));
  });
}
