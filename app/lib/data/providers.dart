import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backup/backup_file_picker.dart';
import 'backup/backup_service.dart';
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

final photoStoreDirProvider = Provider<Directory>(
  (ref) => throw UnimplementedError(
    'photoStoreDirProvider must be overridden at boot',
  ),
);

final photoStoreProvider = Provider<PhotoStore>(
  (ref) => PhotoStore(ref.watch(photoStoreDirProvider)),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    ref.watch(databaseProvider),
    ref.watch(photoStoreProvider),
    ref.watch(photoStoreDirProvider),
  ),
);

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => NativeBackupFilePicker(),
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

final photoBootProvider = FutureProvider<void>((ref) async {
  await ref.watch(photoStoreProvider).purgeTemporary();
  await ref.watch(findRepositoryProvider).purgeOrphanPhotos();
});
