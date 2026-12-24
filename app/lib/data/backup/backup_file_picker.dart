import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

abstract interface class BackupFilePicker {
  Future<bool> saveBackup({
    required String fileName,
    required Uint8List bytes,
    required String dialogTitle,
  });

  Future<Uint8List?> pickBackup({required String dialogTitle});
}

class NativeBackupFilePicker implements BackupFilePicker {
  @override
  Future<bool> saveBackup({
    required String fileName,
    required Uint8List bytes,
    required String dialogTitle,
  }) async {
    final uri = FilePicker.supportsSaveFileFromStream
        ? await FilePicker.saveFileFromStream(
            fileName: fileName,
            data: Stream.value(bytes),
            mimeType: 'application/zip',
            dialogTitle: dialogTitle,
          )
        : await FilePicker.saveFile(
            fileName: fileName,
            bytes: bytes,
            mimeType: 'application/zip',
            dialogTitle: dialogTitle,
          );
    return uri != null;
  }

  @override
  Future<Uint8List?> pickBackup({required String dialogTitle}) async {
    final file = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: FileType.any,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }
}
