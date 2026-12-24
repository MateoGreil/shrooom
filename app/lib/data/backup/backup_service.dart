import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';

import '../db/database.dart';
import '../photo_store.dart';
import 'backup_codec.dart';
import 'backup_merge.dart';
import 'backup_model.dart';

final _backupLocks = Expando<_BackupOperationLock>('shrooom-backup');

class BackupService {
  BackupService(this._db, this._photoStore, this._documentsDir)
    : _codec = BackupCodec();

  final AppDatabase _db;
  final PhotoStore _photoStore;
  final Directory _documentsDir;
  final BackupCodec _codec;

  Future<Uint8List> createBackup() {
    final lock = _backupLocks[_db] ??= _BackupOperationLock();
    return lock.run(_createBackup);
  }

  Future<BackupImportResult> restoreBackup(Uint8List bytes) {
    final lock = _backupLocks[_db] ??= _BackupOperationLock();
    return lock.run(() => _restoreBackup(bytes));
  }

  Future<Uint8List> _createBackup() async {
    final data = await _db.transaction(_readBackupData);
    return _codec.encode(data, databaseVersion: _db.schemaVersion);
  }

  Future<BackupImportResult> _restoreBackup(Uint8List bytes) async {
    final data = _codec.decode(bytes);
    return BackupMerge(_db, _photoStore, _documentsDir).run(data);
  }

  Future<BackupData> _readBackupData() async {
    final species = await (_db.select(
      _db.speciesTable,
    )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
    final spots = await (_db.select(
      _db.spotsTable,
    )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
    final parts = await (_db.select(
      _db.spotPartsTable,
    )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
    final vertices = await (_db.select(
      _db.spotPartVerticesTable,
    )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
    final finds = await (_db.select(
      _db.findsTable,
    )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
    final photoRows = await (_db.select(
      _db.findPhotosTable,
    )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
    final favorites = await (_db.select(
      _db.catalogFavoritesTable,
    )..orderBy([(row) => OrderingTerm(expression: row.speciesId)])).get();
    final photos = <BackupPhoto>[];
    for (final row in photoRows) {
      if (!isSafeBackupFileName(row.fileName)) {
        throw BackupException('Unsafe photo file name');
      }
      final file = _photoStore.permanentFile(row.fileName);
      if (file == null) {
        throw BackupException('Missing photo file: ${row.fileName}');
      }
      final bytes = await file.readAsBytes();
      photos.add(
        BackupPhoto(entry: row, bytes: bytes, sha256: backupHash(bytes)),
      );
    }
    return BackupData(
      species: species,
      spots: spots,
      parts: parts,
      vertices: vertices,
      finds: finds,
      photos: photos,
      favorites: favorites,
    );
  }
}

class _BackupOperationLock {
  Future<void> _tail = Future.value();

  Future<T> run<T>(Future<T> Function() action) async {
    final previous = _tail;
    final completer = Completer<void>();
    _tail = completer.future;
    await previous;
    try {
      return await action();
    } finally {
      completer.complete();
    }
  }
}
