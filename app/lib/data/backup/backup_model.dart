import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../db/database.dart';

class BackupPhoto {
  BackupPhoto({required this.entry, required this.bytes, required this.sha256});

  final FindPhotoEntry entry;
  final Uint8List bytes;
  final String sha256;
}

class BackupData {
  BackupData({
    required List<SpeciesEntry> species,
    required List<SpotEntry> spots,
    required List<SpotPartEntry> parts,
    required List<SpotPartVertexEntry> vertices,
    required List<FindEntry> finds,
    required List<BackupPhoto> photos,
    required List<CatalogFavoriteEntry> favorites,
  }) : species = List.unmodifiable(species),
       spots = List.unmodifiable(spots),
       parts = List.unmodifiable(parts),
       vertices = List.unmodifiable(vertices),
       finds = List.unmodifiable(finds),
       photos = List.unmodifiable(photos),
       favorites = List.unmodifiable(favorites);

  final List<SpeciesEntry> species;
  final List<SpotEntry> spots;
  final List<SpotPartEntry> parts;
  final List<SpotPartVertexEntry> vertices;
  final List<FindEntry> finds;
  final List<BackupPhoto> photos;
  final List<CatalogFavoriteEntry> favorites;

  Iterable<FindPhotoEntry> get findPhotos => photos.map((photo) => photo.entry);
}

class BackupImportResult {
  const BackupImportResult({
    required this.added,
    required this.duplicates,
    required this.restoredPhotos,
  });

  final int added;
  final int duplicates;
  final int restoredPhotos;
}

class BackupException implements Exception {
  const BackupException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => cause == null ? message : '$message: $cause';
}

class BackupFormatException extends BackupException {
  const BackupFormatException(super.message, [super.cause]);
}

bool isSafeBackupFileName(String fileName) {
  return RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$').hasMatch(fileName) &&
      !fileName.contains('..');
}

String backupHash(List<int> bytes) => sha256.convert(bytes).toString();
