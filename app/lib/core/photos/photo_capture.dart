import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/buttons.dart';
import '../utils/exif_photo.dart';
import '../../data/photo_store.dart';

class CapturedPhoto {
  const CapturedPhoto({
    required this.file,
    required this.takenAt,
    required this.latitude,
    required this.longitude,
  });

  final File file;
  final DateTime? takenAt;
  final double? latitude;
  final double? longitude;
}

Future<ImageSource?> pickPhotoSource(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<ImageSource>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              label: l10n.recordTakePhoto,
              icon: 'camera',
              onPressed: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: l10n.recordPickFromGallery,
              icon: 'image',
              onPressed: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<CapturedPhoto?> capturePhoto(
  PhotoStore store,
  ImageSource source,
) async {
  try {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2048,
      imageQuality: 85,
      requestFullMetadata: true,
    );
    if (picked == null) return null;
    return await importPickedPhoto(picked, store);
  } on PlatformException {
    throw const PhotoCaptureFailure();
  }
}

Future<List<CapturedPhoto>> capturePhotos(
  PhotoStore store, {
  required int limit,
}) async {
  try {
    final picked = await ImagePicker().pickMultiImage(
      maxWidth: 2048,
      imageQuality: 85,
      limit: limit,
      requestFullMetadata: true,
    );
    return [
      for (final file in picked.take(limit))
        await importPickedPhoto(file, store),
    ];
  } on PlatformException {
    throw const PhotoCaptureFailure();
  }
}

Future<CapturedPhoto> importPickedPhoto(XFile picked, PhotoStore store) async {
  final bytes = await picked.readAsBytes();
  final extension = p
      .extension(picked.name)
      .replaceFirst('.', '')
      .toLowerCase();
  final file = await store.saveTemporary(
    bytes,
    fileExtension: extension.isEmpty ? 'jpg' : extension,
  );
  final exif = await readExifPhotoData(bytes);
  return CapturedPhoto(
    file: file,
    takenAt: exif.takenAt,
    latitude: exif.latitude,
    longitude: exif.longitude,
  );
}

class PhotoCaptureFailure implements Exception {
  const PhotoCaptureFailure();
}

void showPhotoError(BuildContext context) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).photoPickError)),
  );
}
