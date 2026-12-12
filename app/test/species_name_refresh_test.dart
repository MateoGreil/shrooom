import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/data/catalog/catalog_favorites_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';

import 'support/catalog_fixtures.dart';

AppDatabase _openDatabase() {
  final db = AppDatabase.forTesting(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  addTearDown(db.close);
  return db;
}

Future<Map<String, int>> _speciesRowIds(AppDatabase db) async {
  final rows = await db
      .customSelect('SELECT id, rowid FROM species_table')
      .get();
  return {
    for (final row in rows) row.read<String>('id'): row.read<int>('rowid'),
  };
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'refresh updates only names and keys of stored catalogue IDs in place',
    () async {
      final db = _openDatabase();
      final species = SpeciesRepository(db);
      final favorites = CatalogFavoritesRepository(db);
      final directory = await Directory.systemTemp.createTemp(
        'shrooom-name-refresh',
      );
      addTearDown(() => directory.delete(recursive: true));
      final finds = FindRepository(db, PhotoStore(directory), species);
      final previous = await species.rememberCatalogSpecies(
        testCatalogSpecies(
          fixtureGirolle.id,
          fixtureGirolle.scientificName,
          'Chanterelle',
        ),
      );
      final retired = await species.rememberCatalogSpecies(
        testCatalogSpecies('retired-id', 'Retired species', 'Chanterelle'),
      );
      await species.rememberCatalogSpecies(fixturePleurote);
      final find = await finds.save(
        FindDraft(
          speciesId: previous.id,
          foundAt: DateTime(2026, 10, 1),
          latitude: 48.4,
          longitude: 2.7,
          quantity: 3,
          uncertain: true,
        ),
      );
      await favorites.toggle(previous.id);
      await favorites.toggle(fixtureCepe.id);
      final rowIds = await _speciesRowIds(db);

      await species.refreshCatalogNames(
        () async => [
          fixtureGirolle,
          fixtureCepe,
          testCatalogSpecies(
            fixturePleurote.id,
            fixturePleurote.scientificName,
            '',
          ),
        ],
      );

      final stored = {
        for (final entry in await species.watchAll().first) entry.id: entry,
      };
      expect(await _speciesRowIds(db), rowIds);
      expect(stored[retired.id], retired);
      expect(stored[fixtureCepe.id], isNull);
      expect(stored[fixturePleurote.id]?.name, fixturePleurote.scientificName);
      expect(stored[fixturePleurote.id]?.nameKey, 'pleurotus ostreatus');
      final linked = (await finds.watchAll().first).single;
      expect(linked.find, find);
      expect(linked.species.id, previous.id);
      expect(linked.species.name, 'Girolle');
      expect(linked.species.nameKey, 'girolle');
      expect(await favorites.watchIds().first, {previous.id, fixtureCepe.id});
    },
  );

  test(
    'a failed catalogue load keeps the local species cache usable',
    () async {
      final db = _openDatabase();
      final species = SpeciesRepository(db);
      final previous = await species.rememberCatalogSpecies(fixtureGirolle);

      await species.refreshCatalogNames(() async {
        throw const FormatException('Unreadable bundled catalogue');
      });

      expect(await species.watchAll().first, [previous]);
    },
  );

  test('a failed write rolls back the entire refresh', () async {
    final db = _openDatabase();
    final species = SpeciesRepository(db);
    await species.rememberCatalogSpecies(fixtureGirolle);
    await species.rememberCatalogSpecies(fixtureCepe);
    final before = await species.watchAll().first;
    await db.customStatement('CREATE TABLE refresh_updates (id TEXT)');
    await db.customStatement('''
      CREATE TRIGGER reject_second_name_update BEFORE UPDATE OF name ON species_table
      BEGIN
        SELECT CASE WHEN EXISTS (SELECT id FROM refresh_updates)
          THEN RAISE(ABORT, 'Blocked second update') END;
        INSERT INTO refresh_updates VALUES (NEW.id);
      END
    ''');

    await expectLater(
      species.refreshCatalogNames(
        () async => [
          testCatalogSpecies(
            fixtureGirolle.id,
            fixtureGirolle.scientificName,
            'Chanterelle commune',
          ),
          testCatalogSpecies(
            fixtureCepe.id,
            fixtureCepe.scientificName,
            'Cèpe',
          ),
        ],
      ),
      throwsA(
        predicate(
          (error) => error.toString().contains('Blocked second update'),
        ),
      ),
    );

    expect(await species.watchAll().first, before);
    expect(
      await db.customSelect('SELECT * FROM refresh_updates').get(),
      isEmpty,
    );
  });
}
