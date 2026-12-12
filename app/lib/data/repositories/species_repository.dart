import 'package:drift/drift.dart';

import '../../core/utils/new_id.dart';
import '../db/database.dart';

class SpeciesRepository {
  SpeciesRepository(this._db);

  final AppDatabase _db;

  String _keyFor(String name) => name.trim().toLowerCase();

  Stream<List<SpeciesEntry>> watchAll() {
    return (_db.select(
      _db.speciesTable,
    )..orderBy([(t) => OrderingTerm(expression: t.name)])).watch();
  }

  Stream<List<SpeciesEntry>> suggest(String query, {int limit = 8}) {
    final key = _keyFor(query);
    if (key.isEmpty) return watchAll().map((list) => list.take(limit).toList());
    return (_db.select(_db.speciesTable)
          ..where((t) => t.nameKey.like('$key%') | t.nameKey.like('% $key%'))
          ..orderBy([(t) => OrderingTerm(expression: t.name)])
          ..limit(limit))
        .watch();
  }

  Future<SpeciesEntry?> findByName(String name) async {
    final key = _keyFor(name);
    return (_db.select(_db.speciesTable)
          ..where((t) => t.nameKey.equals(key))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> deleteIfUnused(String id) async {
    await _db.customUpdate(
      'DELETE FROM species_table WHERE id = ? '
      'AND NOT EXISTS (SELECT 1 FROM finds_table WHERE species_id = ?)',
      variables: [Variable.withString(id), Variable.withString(id)],
      updates: {_db.speciesTable},
    );
  }

  Future<SpeciesEntry> getOrCreateByName(String name) async {
    final trimmed = name.trim();
    assert(trimmed.isNotEmpty, 'Le nom d\'espèce ne peut pas être vide');
    final key = _keyFor(trimmed);

    final existing =
        await (_db.select(_db.speciesTable)
              ..where((t) => t.nameKey.equals(key))
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) return existing;

    final id = newId();
    await _db
        .into(_db.speciesTable)
        .insert(
          SpeciesTableCompanion.insert(id: id, name: trimmed, nameKey: key),
        );
    return SpeciesEntry(id: id, name: trimmed, nameKey: key);
  }

  Future<String> rename(String speciesId, String newName) async {
    final trimmed = newName.trim();
    assert(trimmed.isNotEmpty, 'Le nom d\'espèce ne peut pas être vide');
    final key = _keyFor(trimmed);

    final current = await (_db.select(
      _db.speciesTable,
    )..where((t) => t.id.equals(speciesId))).getSingle();
    if (current.nameKey == key) {
      await (_db.update(_db.speciesTable)..where((t) => t.id.equals(speciesId)))
          .write(SpeciesTableCompanion(name: Value(trimmed)));
      return speciesId;
    }

    final existing =
        await (_db.select(_db.speciesTable)
              ..where((t) => t.nameKey.equals(key))
              ..limit(1))
            .getSingleOrNull();
    if (existing == null) {
      await (_db.update(
        _db.speciesTable,
      )..where((t) => t.id.equals(speciesId))).write(
        SpeciesTableCompanion(name: Value(trimmed), nameKey: Value(key)),
      );
      return speciesId;
    }

    await _db.batch((batch) {
      batch.update(
        _db.findsTable,
        FindsTableCompanion(speciesId: Value(existing.id)),
        where: (t) => t.speciesId.equals(speciesId),
      );
      batch.deleteWhere(_db.speciesTable, (t) => t.id.equals(speciesId));
    });
    return existing.id;
  }
}
