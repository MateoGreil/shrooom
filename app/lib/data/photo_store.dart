import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../core/utils/new_id.dart';

Future<Uint8List> previewBytes(
  Uint8List source, {
  int targetWidth = 320,
}) async {
  final codec = await ui.instantiateImageCodec(
    source,
    targetWidth: targetWidth,
  );
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
  codec.dispose();
  frame.image.dispose();
  return data!.buffer.asUint8List();
}

class PhotoStore {
  PhotoStore(this._documentsDir);

  final Directory _documentsDir;

  Directory get _tmpDir {
    final dir = Directory(p.join(_documentsDir.path, 'photos', 'tmp'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Directory get _permanentDir {
    final dir = Directory(p.join(_documentsDir.path, 'photos'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<File> saveTemporary(Uint8List bytes, {required String fileExtension}) {
    return _write(_tmpDir, bytes, fileExtension);
  }

  Future<File> savePermanent(Uint8List bytes, {required String fileExtension}) {
    return _write(_permanentDir, bytes, fileExtension);
  }

  Future<File> _write(
    Directory dir,
    Uint8List bytes,
    String fileExtension,
  ) async {
    final name = '${newId()}.$fileExtension';
    final file = File(p.join(dir.path, name));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  File? temporaryFile(String fileName) {
    final f = File(p.join(_tmpDir.path, fileName));
    return f.existsSync() ? f : null;
  }

  File? permanentFile(String fileName) {
    final f = File(p.join(_permanentDir.path, fileName));
    return f.existsSync() ? f : null;
  }

  Future<String> promoteToPermanent(String fileName) async {
    final source = File(p.join(_tmpDir.path, fileName));
    if (!source.existsSync()) return fileName;
    final target = p.join(_permanentDir.path, fileName);
    await source.rename(target);
    return p.basename(target);
  }

  Future<void> deleteTemporary(String fileName) async {
    final f = File(p.join(_tmpDir.path, fileName));
    if (f.existsSync()) await f.delete();
  }

  Future<void> deletePermanent(String fileName) async {
    final f = File(p.join(_permanentDir.path, fileName));
    if (f.existsSync()) await f.delete();
  }

  Future<void> purgeUnreferenced(Set<String> referencedFiles) async {
    try {
      await for (final entity in _permanentDir.list(followLinks: false)) {
        if (entity is File &&
            !referencedFiles.contains(p.basename(entity.path))) {
          await entity.delete();
        }
      }
    } on FileSystemException {
      return;
    }
  }

  Future<void> purgeTemporary() async {
    try {
      await for (final entity in _tmpDir.list()) {
        if (entity is File) await entity.delete();
      }
    } on FileSystemException {
      return;
    }
  }
}
