import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../catalog/catalog_model.dart';
import '../db/database.dart';

class SpeciesRepository {
  SpeciesRepository(this._db);

  final AppDatabase _db;

  Stream<List<SpeciesEntry>> watchAll() {
    return (_db.select(
      _db.speciesTable,
    )..orderBy([(t) => OrderingTerm(expression: t.name)])).watch();
  }

  Future<void> refreshCatalogNames(
    Future<List<CatalogSpecies>> Function() loadIndex,
  ) async {
    final List<CatalogSpecies> index;
    try {
      index = await loadIndex();
    } catch (error) {
      debugPrint('catalogue index unavailable for the name sync: $error');
      return;
    }
    final byId = {for (final species in index) species.id: _entryFor(species)};
    await _db.transaction(() async {
      final stored = await _db.select(_db.speciesTable).get();
      await _db.batch((batch) {
        for (final entry in stored) {
          final refreshed = byId[entry.id];
          if (refreshed == null || refreshed == entry) continue;
          batch.update(
            _db.speciesTable,
            SpeciesTableCompanion(
              name: Value(refreshed.name),
              nameKey: Value(refreshed.nameKey),
            ),
            where: (row) => row.id.equals(entry.id),
          );
        }
      });
    });
  }

  Future<SpeciesEntry> rememberCatalogSpecies(CatalogSpecies species) async {
    final entry = _entryFor(species);
    await _db.into(_db.speciesTable).insertOnConflictUpdate(entry);
    return entry;
  }

  SpeciesEntry _entryFor(CatalogSpecies species) {
    final name = species.displayName;
    return SpeciesEntry(
      id: species.id,
      name: name,
      nameKey: name.toLowerCase(),
    );
  }
}
