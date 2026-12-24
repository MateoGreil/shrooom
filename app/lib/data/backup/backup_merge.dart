import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../db/database.dart';
import '../photo_store.dart';
import 'backup_model.dart';

class BackupMerge {
  BackupMerge(this._db, this._photoStore, this._documentsDir);

  final AppDatabase _db;
  final PhotoStore _photoStore;
  final Directory _documentsDir;

  Future<BackupImportResult> run(BackupData data) async {
    final existingSpecies = {
      for (final row in await _db.select(_db.speciesTable).get()) row.id: row,
    };
    final existingSpots = {
      for (final row in await _db.select(_db.spotsTable).get()) row.id: row,
    };
    final existingParts = {
      for (final row in await _db.select(_db.spotPartsTable).get()) row.id: row,
    };
    final existingVertices = {
      for (final row in await _db.select(_db.spotPartVerticesTable).get())
        row.id: row,
    };
    final existingFinds = {
      for (final row in await _db.select(_db.findsTable).get()) row.id: row,
    };
    final existingPhotos = {
      for (final row in await _db.select(_db.findPhotosTable).get())
        row.id: row,
    };
    final existingFavorites =
        (await _db.select(_db.catalogFavoritesTable).get())
            .map((row) => row.speciesId)
            .toSet();

    var added = 0;
    var duplicates = 0;
    var restoredPhotos = 0;
    final speciesInserts = <SpeciesEntry>[];
    final spotInserts = <SpotEntry>[];
    final partInserts = <SpotPartEntry>[];
    final vertexInserts = <SpotPartVertexEntry>[];
    final findInserts = <FindEntry>[];
    final photoInserts = <FindPhotoEntry>[];
    final favoriteInserts = <CatalogFavoriteEntry>[];
    final plannedPhotos = <String, BackupPhoto>{};
    final plannedPhotoKeys = <String>{};

    void account<T>(_Resolution<T> resolution, List<T> inserts) {
      if (resolution.isNew) {
        inserts.add(resolution.value);
        added++;
      } else {
        duplicates++;
      }
    }

    for (final row in data.species) {
      if (existingSpecies.containsKey(row.id)) {
        duplicates++;
      } else {
        speciesInserts.add(row);
        added++;
      }
    }
    for (final row in data.favorites) {
      if (existingFavorites.contains(row.speciesId)) {
        duplicates++;
      } else {
        favoriteInserts.add(row);
        added++;
      }
    }

    final spotMapper = _ImportMapper<SpotEntry>(
      'spot',
      existingSpots,
      _rowsEqual,
    );
    final spotTargets = <String, String>{};
    for (final row in data.spots) {
      final resolution = await spotMapper.resolve(
        row.id,
        (targetId) => row.copyWith(id: targetId),
      );
      spotTargets[row.id] = resolution.targetId;
      account(resolution, spotInserts);
    }

    final partMapper = _ImportMapper<SpotPartEntry>(
      'spot-part',
      existingParts,
      _rowsEqual,
    );
    final partTargets = <String, String>{};
    for (final row in data.parts) {
      final targetSpotId = spotTargets[row.spotId]!;
      final resolution = await partMapper.resolve(
        row.id,
        (targetId) => row.copyWith(id: targetId, spotId: targetSpotId),
      );
      partTargets[row.id] = resolution.targetId;
      account(resolution, partInserts);
    }

    final vertexMapper = _ImportMapper<SpotPartVertexEntry>(
      'spot-vertex',
      existingVertices,
      _rowsEqual,
    );
    for (final row in data.vertices) {
      final targetPartId = partTargets[row.partId]!;
      final resolution = await vertexMapper.resolve(
        row.id,
        (targetId) => row.copyWith(id: targetId, partId: targetPartId),
      );
      account(resolution, vertexInserts);
    }

    final findMapper = _ImportMapper<FindEntry>(
      'find',
      existingFinds,
      _rowsEqual,
    );
    final findTargets = <String, String>{};
    for (final row in data.finds) {
      final targetSpotId = row.spotId == null ? null : spotTargets[row.spotId]!;
      final resolution = await findMapper.resolve(
        row.id,
        (targetId) => row.copyWith(id: targetId, spotId: Value(targetSpotId)),
      );
      findTargets[row.id] = resolution.targetId;
      account(resolution, findInserts);
    }

    final photoMapper = _ImportMapper<FindPhotoEntry>(
      'find-photo',
      existingPhotos,
      _rowsEqual,
    );
    final photoFileNames = <String, String>{};

    Future<String> resolvePhotoFileName(
      BackupPhoto photo,
      String targetPhotoId,
      String targetFindId,
    ) async {
      final cacheKey = '$targetPhotoId:$targetFindId:${photo.entry.id}';
      final cached = photoFileNames[cacheKey];
      if (cached != null) return cached;

      final local = existingPhotos[targetPhotoId];
      if (local != null &&
          isSafeBackupFileName(local.fileName) &&
          _samePhotoDetails(local, photo.entry, targetFindId)) {
        final localFile = _photoStore.permanentFile(local.fileName);
        if (localFile == null ||
            backupHash(await localFile.readAsBytes()) == photo.sha256) {
          photoFileNames[cacheKey] = local.fileName;
          return local.fileName;
        }
      }

      final extension = p.extension(photo.entry.fileName);
      final safeExtension = RegExp(r'^\.[A-Za-z0-9]{1,8}$').hasMatch(extension)
          ? extension
          : '.bin';
      for (var attempt = 0; ; attempt++) {
        final fileName =
            '${_derivedId('photo-file', photo.entry.id, attempt)}$safeExtension';
        if (plannedPhotoKeys.contains(_photoFileKey(fileName)) ||
            existingPhotos.values.any(
              (row) => _photoFileKey(row.fileName) == _photoFileKey(fileName),
            )) {
          continue;
        }
        final file = _photoStore.permanentFile(fileName);
        if (file != null) continue;
        photoFileNames[cacheKey] = fileName;
        return fileName;
      }
    }

    for (final photo in data.photos) {
      final targetFindId = findTargets[photo.entry.findId]!;
      final resolution = await photoMapper.resolve(
        photo.entry.id,
        (targetId) async => photo.entry.copyWith(
          id: targetId,
          findId: targetFindId,
          fileName: await resolvePhotoFileName(photo, targetId, targetFindId),
        ),
      );
      final fileName = resolution.value.fileName;
      final file = _photoStore.permanentFile(fileName);
      if (file == null) {
        if (!plannedPhotoKeys.add(_photoFileKey(fileName))) {
          throw BackupException('Unexpected shared photo file: $fileName');
        }
        plannedPhotos[fileName] = photo;
        if (!resolution.isNew) restoredPhotos++;
      } else if (backupHash(await file.readAsBytes()) != photo.sha256) {
        throw BackupException('Photo file conflict: $fileName');
      }
      account(resolution, photoInserts);
    }

    final writtenFiles = <File>[];
    try {
      for (final entry in plannedPhotos.entries) {
        final photo = entry.value;
        final file = File(p.join(_documentsDir.path, 'photos', entry.key));
        await file.parent.create(recursive: true);
        try {
          await file.create(exclusive: true);
        } on FileSystemException catch (error) {
          throw BackupException('Photo file conflict: ${entry.key}', error);
        }
        writtenFiles.add(file);
        await file.writeAsBytes(photo.bytes, flush: true);
      }

      await _db.transaction(() async {
        await _db.batch((batch) {
          for (final row in speciesInserts) {
            batch.insert(_db.speciesTable, row);
          }
          for (final row in spotInserts) {
            batch.insert(_db.spotsTable, row);
          }
          for (final row in partInserts) {
            batch.insert(_db.spotPartsTable, row);
          }
          for (final row in vertexInserts) {
            batch.insert(_db.spotPartVerticesTable, row);
          }
          for (final row in findInserts) {
            batch.insert(_db.findsTable, row);
          }
          for (final row in photoInserts) {
            batch.insert(_db.findPhotosTable, row);
          }
          for (final row in favoriteInserts) {
            batch.insert(_db.catalogFavoritesTable, row);
          }
        });
        final violations = await _db
            .customSelect('PRAGMA foreign_key_check')
            .get();
        if (violations.isNotEmpty) {
          throw const BackupException('Backup foreign key check failed');
        }
      });
    } catch (_) {
      for (final file in writtenFiles) {
        try {
          final references =
              await (_db.selectOnly(_db.findPhotosTable)
                    ..addColumns([_db.findPhotosTable.id])
                    ..where(
                      _db.findPhotosTable.fileName.lower().equals(
                        _photoFileKey(p.basename(file.path)),
                      ),
                    )
                    ..limit(1))
                  .get();
          if (references.isEmpty && file.existsSync()) await file.delete();
        } catch (_) {
          continue;
        }
      }
      rethrow;
    }

    return BackupImportResult(
      added: added,
      duplicates: duplicates,
      restoredPhotos: restoredPhotos,
    );
  }
}

bool _rowsEqual<T>(T a, T b) => a == b;

String _photoFileKey(String fileName) => fileName.toLowerCase();

bool _samePhotoDetails(
  FindPhotoEntry local,
  FindPhotoEntry incoming,
  String targetFindId,
) {
  return local.findId == targetFindId &&
      local.latitude == incoming.latitude &&
      local.longitude == incoming.longitude &&
      local.takenAt == incoming.takenAt &&
      local.createdAt == incoming.createdAt;
}

final _uuid = Uuid();

String _derivedId(String kind, String sourceId, int attempt) {
  return _uuid.v5(
    Namespace.url.value,
    'shrooom-backup:$kind:$sourceId:$attempt',
  );
}

class _Resolution<T> {
  const _Resolution({
    required this.targetId,
    required this.value,
    required this.isNew,
  });

  final String targetId;
  final T value;
  final bool isNew;
}

class _ImportMapper<T> {
  _ImportMapper(this._kind, this._existing, this._equals);

  final String _kind;
  final Map<String, T> _existing;
  final bool Function(T, T) _equals;
  final _resolutions = <String, _Resolution<T>>{};
  final _claimed = <String>{};

  Future<_Resolution<T>> resolve(
    String sourceId,
    FutureOr<T> Function(String targetId) build,
  ) async {
    final cached = _resolutions[sourceId];
    if (cached != null) return cached;

    for (var attempt = 0; ; attempt++) {
      final targetId = attempt == 0
          ? sourceId
          : _derivedId(_kind, sourceId, attempt);
      if (_claimed.contains(targetId)) continue;
      final candidate = await build(targetId);
      final local = _existing[targetId];
      if (local == null || _equals(local, candidate)) {
        final resolution = _Resolution(
          targetId: targetId,
          value: candidate,
          isNew: local == null,
        );
        _claimed.add(targetId);
        _resolutions[sourceId] = resolution;
        return resolution;
      }
    }
  }
}
