import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database.dart';
import '../providers.dart';

class CatalogFavoritesRepository {
  CatalogFavoritesRepository(this._db);

  final AppDatabase _db;

  Future<void> toggle(String speciesId) => _db.transaction(() async {
    final table = _db.catalogFavoritesTable;
    final deleted = await (_db.delete(
      table,
    )..where((favorite) => favorite.speciesId.equals(speciesId))).go();
    if (deleted == 0) {
      await _db
          .into(table)
          .insert(CatalogFavoritesTableCompanion.insert(speciesId: speciesId));
    }
  });

  Stream<Set<String>> watchIds() => _db
      .select(_db.catalogFavoritesTable)
      .watch()
      .map(
        (favorites) => Set.unmodifiable(favorites.map((row) => row.speciesId)),
      );
}

final catalogFavoritesRepositoryProvider = Provider<CatalogFavoritesRepository>(
  (ref) => CatalogFavoritesRepository(ref.watch(databaseProvider)),
);

final catalogFavoriteIdsProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(catalogFavoritesRepositoryProvider).watchIds(),
);
