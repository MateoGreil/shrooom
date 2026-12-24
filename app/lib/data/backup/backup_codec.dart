import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../db/database.dart';
import 'backup_model.dart';

class BackupCodec {
  const BackupCodec();

  static const _format = 'shrooom-backup';
  static const _version = 1;
  static const _manifestName = 'backup.json';

  Uint8List encode(
    BackupData data, {
    required int databaseVersion,
    DateTime? createdAt,
  }) {
    _validateReferences(data);
    final manifestPhotos = <Map<String, dynamic>>[];
    final archive = Archive();
    for (var index = 0; index < data.photos.length; index++) {
      final photo = data.photos[index];
      final hash = backupHash(photo.bytes);
      if (hash != photo.sha256) {
        throw BackupException('Photo checksum does not match its content');
      }
      final contentName = 'photos/$index';
      manifestPhotos.add({
        ...photo.entry.toJson(),
        'content': contentName,
        'sha256': hash,
      });
      archive.add(
        ArchiveFile.noCompress(contentName, photo.bytes.length, photo.bytes),
      );
    }
    final manifest = {
      'format': _format,
      'version': _version,
      'createdAt': (createdAt ?? DateTime.now().toUtc()).toIso8601String(),
      'databaseVersion': databaseVersion,
      'species': data.species.map((row) => row.toJson()).toList(),
      'spots': data.spots.map((row) => row.toJson()).toList(),
      'spotParts': data.parts.map((row) => row.toJson()).toList(),
      'spotPartVertices': data.vertices.map((row) => row.toJson()).toList(),
      'finds': data.finds.map((row) => row.toJson()).toList(),
      'findPhotos': manifestPhotos,
      'favorites': data.favorites.map((row) => row.toJson()).toList(),
    };
    archive.add(ArchiveFile.string(_manifestName, jsonEncode(manifest)));
    return ZipEncoder().encodeBytes(archive);
  }

  BackupData decode(Uint8List bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes, verify: true);
      final manifestFile = archive.find(_manifestName);
      if (manifestFile == null || !manifestFile.isFile) {
        throw const BackupFormatException('Missing backup manifest');
      }
      final decoded = jsonDecode(utf8.decode(manifestFile.content));
      if (decoded is! Map) {
        throw const BackupFormatException('Invalid backup manifest');
      }
      final root = Map<String, dynamic>.from(decoded);
      if (root['format'] != _format ||
          root['version'] is! int ||
          root['version'] != _version) {
        throw const BackupFormatException('Unsupported backup format');
      }
      if (root.containsKey('databaseVersion') &&
          root['databaseVersion'] is! int) {
        throw const BackupFormatException('Invalid database version');
      }
      if (root.containsKey('createdAt') &&
          (root['createdAt'] is! String ||
              DateTime.tryParse(root['createdAt'] as String) == null)) {
        throw const BackupFormatException('Invalid creation date');
      }

      final species = _parseRows(
        root,
        'species',
        SpeciesEntry.fromJson,
        (row) => row.id,
      );
      final spots = _parseRows(
        root,
        'spots',
        SpotEntry.fromJson,
        (row) => row.id,
      );
      final parts = _parseRows(
        root,
        'spotParts',
        SpotPartEntry.fromJson,
        (row) => row.id,
      );
      final vertices = _parseRows(
        root,
        'spotPartVertices',
        SpotPartVertexEntry.fromJson,
        (row) => row.id,
      );
      final finds = _parseRows(
        root,
        'finds',
        FindEntry.fromJson,
        (row) => row.id,
      );
      final favorites = _parseRows(
        root,
        'favorites',
        CatalogFavoriteEntry.fromJson,
        (row) => row.speciesId,
      );
      final photos = _parsePhotos(root, archive);
      final data = BackupData(
        species: species,
        spots: spots,
        parts: parts,
        vertices: vertices,
        finds: finds,
        photos: photos,
        favorites: favorites,
      );
      _validateReferences(data);
      return data;
    } on BackupFormatException {
      rethrow;
    } catch (error) {
      throw BackupFormatException('Unable to read backup', error);
    }
  }

  List<T> _parseRows<T>(
    Map<String, dynamic> root,
    String key,
    T Function(Map<String, dynamic>) parse,
    String Function(T) id,
  ) {
    final value = root[key];
    if (value is! List) {
      throw BackupFormatException('Missing $key rows');
    }
    final rows = <T>[];
    final ids = <String>{};
    for (final item in value) {
      if (item is! Map) {
        throw BackupFormatException('Invalid $key row');
      }
      final row = parse(Map<String, dynamic>.from(item));
      final rowId = id(row);
      if (rowId.isEmpty || !ids.add(rowId)) {
        throw BackupFormatException('Invalid or duplicate $key ID');
      }
      rows.add(row);
    }
    rows.sort((a, b) => id(a).compareTo(id(b)));
    return rows;
  }

  List<BackupPhoto> _parsePhotos(Map<String, dynamic> root, Archive archive) {
    final value = root['findPhotos'];
    if (value is! List) {
      throw const BackupFormatException('Missing findPhotos rows');
    }
    final photos = <BackupPhoto>[];
    final ids = <String>{};
    for (final item in value) {
      if (item is! Map) {
        throw const BackupFormatException('Invalid findPhotos row');
      }
      final json = Map<String, dynamic>.from(item);
      final entry = FindPhotoEntry.fromJson(json);
      final contentName = json['content'];
      final expectedHash = json['sha256'];
      if (entry.id.isEmpty ||
          !ids.add(entry.id) ||
          !isSafeBackupFileName(entry.fileName) ||
          contentName is! String ||
          !RegExp(r'^photos/[A-Za-z0-9][A-Za-z0-9._-]*$')
              .hasMatch(contentName) ||
          expectedHash is! String) {
        throw const BackupFormatException('Invalid photo declaration');
      }
      final content = archive.find(contentName);
      if (content == null || !content.isFile) {
        throw const BackupFormatException('Missing photo content');
      }
      final bytes = content.content;
      if (backupHash(bytes) != expectedHash) {
        throw const BackupFormatException('Photo checksum mismatch');
      }
      photos.add(BackupPhoto(entry: entry, bytes: bytes, sha256: expectedHash));
    }
    photos.sort((a, b) => a.entry.id.compareTo(b.entry.id));
    return photos;
  }

  void _validateReferences(BackupData data) {
    final species = {for (final row in data.species) row.id: row};
    final spots = {for (final row in data.spots) row.id: row};
    final parts = {for (final row in data.parts) row.id: row};
    final finds = {for (final row in data.finds) row.id: row};

    for (final spot in data.spots) {
      if (spot.speciesId != null && !species.containsKey(spot.speciesId)) {
        throw const BackupFormatException('Spot references missing species');
      }
    }
    for (final part in data.parts) {
      if (!spots.containsKey(part.spotId) ||
          !{'point', 'circle', 'area'}.contains(part.kind)) {
        throw const BackupFormatException('Invalid spot part');
      }
      if (part.kind != 'area' &&
          (part.centerLatitude == null || part.centerLongitude == null)) {
        throw const BackupFormatException('Invalid spot part center');
      }
      if (part.kind == 'circle' && part.radiusMeters == null) {
        throw const BackupFormatException('Invalid spot circle');
      }
    }
    for (final vertex in data.vertices) {
      if (!parts.containsKey(vertex.partId)) {
        throw const BackupFormatException('Vertex references missing part');
      }
    }
    for (final find in data.finds) {
      if (!species.containsKey(find.speciesId)) {
        throw const BackupFormatException('Find references missing species');
      }
      if (find.spotId case final spotId?) {
        final spot = spots[spotId];
        if (spot == null || spot.speciesId != find.speciesId) {
          throw const BackupFormatException('Find references invalid spot');
        }
      }
    }
    for (final photo in data.findPhotos) {
      if (!finds.containsKey(photo.findId)) {
        throw const BackupFormatException('Photo references missing find');
      }
    }
  }
}
