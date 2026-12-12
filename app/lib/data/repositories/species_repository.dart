import 'package:drift/drift.dart';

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

  Future<SpeciesEntry> rememberCatalogSpecies(CatalogSpecies species) async {
    final entry = SpeciesEntry(
      id: species.id,
      name: species.displayName,
      nameKey: species.displayName.toLowerCase(),
    );
    await _db.into(_db.speciesTable).insertOnConflictUpdate(entry);
    return entry;
  }
}
