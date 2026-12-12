import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/exif_photo.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/flow_footer.dart';
import '../../shared/widgets/photo_tile.dart';
import 'record_controller.dart';
import 'record_step_scaffold.dart';

const int maxRecordPhotos = 6;

class RecordStepPhoto extends ConsumerStatefulWidget {
  const RecordStepPhoto({
    super.key,
    required this.onCancel,
    this.cancelLabel,
    required this.onContinue,
  });

  final VoidCallback onCancel;
  final String? cancelLabel;
  final VoidCallback onContinue;

  @override
  ConsumerState<RecordStepPhoto> createState() => _RecordStepPhotoState();
}

class _RecordStepPhotoState extends ConsumerState<RecordStepPhoto> {
  bool _picking = false;

  Future<void> _pick(ImageSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2048,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final controller = ref.read(recordControllerProvider.notifier);
      final exif = await readExifPhotoData(bytes);
      await controller.addPhoto(
        bytes,
        fileExtension: _extensionOf(file.name),
        latitude: exif.latitude,
        longitude: exif.longitude,
        takenAt: exif.takenAt,
      );
      final lat = exif.latitude;
      final lng = exif.longitude;
      if (lat != null &&
          lng != null &&
          ref.read(recordControllerProvider).pin == null) {
        controller.setPin(LatLng(lat, lng));
      }
      final takenAt = exif.takenAt;
      if (takenAt != null &&
          ref.read(recordControllerProvider).foundAt == null) {
        controller.setFoundAt(takenAt);
      }
    } on PlatformException {
      return;
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return 'jpg';
    return name.substring(dot + 1).toLowerCase();
  }

  Future<void> _chooseSource() async {
    final l10n = AppLocalizations.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(
                label: l10n.recordTakePhoto,
                icon: 'camera',
                onPressed: () => Navigator.pop(context, ImageSource.camera),
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: l10n.recordPickFromGallery,
                icon: 'image',
                onPressed: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null) await _pick(source);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photos = ref.watch(recordControllerProvider.select((d) => d.photos));
    final controller = ref.read(recordControllerProvider.notifier);
    final canAdd = photos.length < maxRecordPhotos && !_picking;

    return RecordStepScaffold(
      step: 0,
      title: l10n.recordStep1Title,
      subtitle: l10n.recordStep1Subtitle,
      onCancel: widget.onCancel,
      cancelLabel: widget.cancelLabel,
      footer: FlowFooter(
        label: l10n.actionContinue,
        onPressed: widget.onContinue,
      ),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < photos.length; i++)
              PhotoTile(
                key: ObjectKey(photos[i]),
                bytes: photos[i].thumbnail,
                removeLabel: l10n.semanticsRemovePhoto,
                onRemove: () => controller.removePhoto(i),
              ),
            if (photos.length < maxRecordPhotos)
              PhotoAddTile(
                semanticLabel: l10n.semanticsAddPhoto,
                onTap: canAdd ? _chooseSource : () {},
              ),
          ],
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: l10n.recordTakePhoto,
          icon: 'camera',
          onPressed: canAdd ? () => _pick(ImageSource.camera) : null,
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: l10n.recordPickFromGallery,
          icon: 'image',
          onPressed: canAdd ? () => _pick(ImageSource.gallery) : null,
        ),
        if (_picking) ...[
          const SizedBox(height: 16),
          const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.forest,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
