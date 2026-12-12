import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';
import 'photo_store.dart';
import 'repositories/find_repository.dart';
import 'repositories/species_repository.dart';
import 'repositories/spot_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Dossier documents de l'app — surchargé dans main() au boot.
final photoStoreDirProvider = Provider<Directory>(
  (ref) => throw UnimplementedError(
    'photoStoreDirProvider doit être surchargé au boot',
  ),
);

final photoStoreProvider = Provider<PhotoStore>(
  (ref) => PhotoStore(ref.watch(photoStoreDirProvider)),
);

final speciesRepositoryProvider = Provider<SpeciesRepository>(
  (ref) => SpeciesRepository(ref.watch(databaseProvider)),
);

final spotRepositoryProvider = Provider<SpotRepository>(
  (ref) => SpotRepository(ref.watch(databaseProvider)),
);

final findRepositoryProvider = Provider<FindRepository>(
  (ref) => FindRepository(
    ref.watch(databaseProvider),
    ref.watch(photoStoreProvider),
    ref.watch(speciesRepositoryProvider),
  ),
);

final speciesProvider = StreamProvider<List<SpeciesEntry>>(
  (ref) => ref.watch(speciesRepositoryProvider).watchAll(),
);

final spotsProvider = StreamProvider<List<SpotWithParts>>(
  (ref) => ref.watch(spotRepositoryProvider).watchAll(),
);

final findsProvider = StreamProvider<List<FindWithDetails>>(
  (ref) => ref.watch(findRepositoryProvider).watchAll(),
);
