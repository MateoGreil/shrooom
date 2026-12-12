import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/data/catalog/catalog_favorites_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/providers.dart';

import 'support/catalog_fixtures.dart';

AppDatabase _memoryDatabase() => AppDatabase.forTesting(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'watchIds emits added and removed favorites without logged finds',
    () async {
      final db = _memoryDatabase();
      addTearDown(db.close);
      final favorites = CatalogFavoritesRepository(db);
      final ids = StreamIterator(favorites.watchIds());
      addTearDown(ids.cancel);

      Future<void> expectIds(Set<String> expected) async {
        expect(await ids.moveNext(), isTrue);
        expect(ids.current, expected);
      }

      await expectIds({});
      await favorites.toggle(fixtureGirolle.id);
      await expectIds({fixtureGirolle.id});
      await favorites.toggle(fixtureCepe.id);
      await expectIds({fixtureGirolle.id, fixtureCepe.id});
      await favorites.toggle(fixtureGirolle.id);
      await expectIds({fixtureCepe.id});
      await favorites.toggle(fixtureCepe.id);
      await expectIds({});
      expect(await db.select(db.speciesTable).get(), isEmpty);
    },
  );

  test('favorites and removals persist across database reopen', () async {
    final directory = await Directory.systemTemp.createTemp(
      'shrooom-favorites',
    );
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/shrooom.sqlite');
    final db = AppDatabase.forTesting(NativeDatabase(file));
    try {
      final favorites = CatalogFavoritesRepository(db);
      await favorites.toggle(fixtureGirolle.id);
      await favorites.toggle(fixtureCepe.id);
      await favorites.toggle(fixtureCepe.id);
    } finally {
      await db.close();
    }

    final reopened = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(reopened.close);
    final container = ProviderContainer.test(
      overrides: [databaseProvider.overrideWithValue(reopened)],
    );
    final ids = container.listen(catalogFavoriteIdsProvider.future, (_, _) {});
    expect(await ids.read(), {fixtureGirolle.id});
  });

  test('concurrent toggles of one id apply every toggle', () async {
    final db = _memoryDatabase();
    addTearDown(db.close);
    final favorites = CatalogFavoritesRepository(db);
    final speciesId = fixtureGirolle.id;

    await Future.wait([
      favorites.toggle(speciesId),
      favorites.toggle(speciesId),
    ]);
    expect(await favorites.watchIds().first, isEmpty);

    await favorites.toggle(speciesId);
    await Future.wait([
      favorites.toggle(speciesId),
      favorites.toggle(speciesId),
    ]);
    expect(await favorites.watchIds().first, {speciesId});
  });
}
