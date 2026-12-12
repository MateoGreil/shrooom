import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/exif_photo.dart';
import '../../data/db/database.dart';
import '../../data/photo_store.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../record/record_controller.dart';
import '../record/record_step_location.dart';

final harvestProvider = StreamProvider.autoDispose
    .family<FindWithDetails?, String>((ref, findId) {
      return ref.watch(findRepositoryProvider).watchById(findId);
    });

class HarvestScreen extends ConsumerWidget {
  const HarvestScreen({super.key, required this.findId});

  final String findId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entry = ref.watch(harvestProvider(findId)).value;

    if (entry == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final quantity = entry.find.quantity ?? 1;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            8,
            AppSpacing.screenHorizontal,
            30,
          ),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const ShroomIcon('chevron-left', size: 22),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _openEditSheet(context, ref, entry),
                  child: Text(l10n.harvestEdit),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              entry.species.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  DateFormat(
                    'EEEE d MMMM · HH:mm',
                    l10n.localeName,
                  ).format(entry.find.foundAt),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(width: 8),
                if (quantity > 1) CountChip(count: quantity),
                const SizedBox(width: 8),
                if (entry.find.uncertain) const UncertainChip(),
              ],
            ),
            const SizedBox(height: 18),
            _PhotoGrid(
              photos: entry.photos,
              photoStore: ref.watch(photoStoreProvider),
              onAddPhoto: () => _addPhoto(context, ref),
            ),
            const SizedBox(height: 18),
            _LocationRow(
              entry: entry,
              onTap: () {
                ref.invalidate(currentLocationProvider);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EditLocationScreen(
                      findId: entry.find.id,
                      initial:
                          entry.find.latitude == null ||
                              entry.find.longitude == null
                          ? null
                          : LatLng(entry.find.latitude!, entry.find.longitude!),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEditSheet(
    BuildContext context,
    WidgetRef ref,
    FindWithDetails entry,
  ) async {
    final repo = ref.read(findRepositoryProvider);
    final speciesRepo = ref.read(speciesRepositoryProvider);
    final l10n = AppLocalizations.of(context);

    final quantityNotifier = ValueNotifier<int>(entry.find.quantity ?? 1);
    final uncertainNotifier = ValueNotifier<bool>(entry.find.uncertain);
    final nameController = TextEditingController(text: entry.species.name);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.harvestEditTitle,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 18),
              _SheetLabel(l10n.harvestSpeciesLabel),
              TextField(controller: nameController),
              const SizedBox(height: 14),
              _SheetLabel(l10n.harvestQuantity),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (quantityNotifier.value > 1) {
                        quantityNotifier.value--;
                        setSheetState(() {});
                      }
                    },
                    icon: const Icon(Icons.remove),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: quantityNotifier,
                    builder: (context, value, _) => Text(
                      '×$value',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      quantityNotifier.value++;
                      setSheetState(() {});
                    },
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.harvestUncertainLabel),
                value: uncertainNotifier.value,
                onChanged: (value) {
                  uncertainNotifier.value = value;
                  setSheetState(() {});
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: l10n.harvestSave,
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: () =>
                        _confirmDelete(context, sheetContext, repo, entry),
                    child: Text(
                      l10n.harvestDelete,
                      style: const TextStyle(color: AppColors.terraInk),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    final newName = nameController.text.trim();
    if (newName.isNotEmpty && newName != entry.species.name) {
      await speciesRepo.rename(entry.species.id, newName);
    }
    await repo.update(
      entry.find.id,
      quantity: quantityNotifier.value,
      uncertain: uncertainNotifier.value,
    );
    quantityNotifier.dispose();
    uncertainNotifier.dispose();
    nameController.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BuildContext sheetContext,
    FindRepository repo,
    FindWithDetails entry,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: sheetContext,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.harvestDelete),
        content: Text(l10n.harvestDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.harvestDelete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await repo.delete(entry.find.id);
      if (sheetContext.mounted) Navigator.pop(sheetContext);
      if (context.mounted) Navigator.of(context).maybePop();
    }
  }

  Future<void> _addPhoto(BuildContext context, WidgetRef ref) async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.camera);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final extension = p
          .extension(picked.name)
          .replaceFirst('.', '')
          .toLowerCase();
      final store = ref.read(photoStoreProvider);
      final file = await store.saveTemporary(
        bytes,
        fileExtension: extension.isEmpty ? 'jpg' : extension,
      );
      final exif = await readExifPhotoData(bytes);
      await ref
          .read(findRepositoryProvider)
          .addPhoto(
            findId,
            DraftPhoto(
              fileName: p.basename(file.path),
              latitude: exif.latitude,
              longitude: exif.longitude,
              takenAt: exif.takenAt,
            ),
          );
    } catch (_) {
      return;
    }
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.muted,
      ),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({
    required this.photos,
    required this.photoStore,
    required this.onAddPhoto,
  });

  final List<FindPhotoEntry> photos;
  final PhotoStore photoStore;
  final VoidCallback onAddPhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: photos.length + 1,
      itemBuilder: (context, index) {
        if (index == photos.length) {
          return Semantics(
            button: true,
            label: l10n.harvestAddPhoto,
            child: Material(
              color: AppColors.surfaceAlt,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: InkWell(
                onTap: onAddPhoto,
                child: const Center(
                  child: ShroomIcon('camera', size: 24, color: AppColors.muted),
                ),
              ),
            ),
          );
        }
        final file = photoStore.permanentFile(photos[index].fileName);
        if (file == null) {
          return Container(color: AppColors.surfaceAlt);
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(file, fit: BoxFit.cover),
        );
      },
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({required this.entry, required this.onTap});

  final FindWithDetails entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final latitude = entry.find.latitude;
    final longitude = entry.find.longitude;
    final color = latitude == null || longitude == null
        ? AppColors.muted
        : AppColors.terraInk;
    return Semantics(
      button: true,
      label: l10n.harvestEditPosition,
      child: Material(
        color: AppColors.surfaceAlt,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              spacing: 8,
              children: [
                ShroomIcon('pin', size: 18, color: color),
                Expanded(
                  child: latitude == null || longitude == null
                      ? Text(
                          l10n.harvestNoLocation,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        )
                      : _coordinates(l10n, latitude, longitude),
                ),
                const ShroomIcon(
                  'chevron-right',
                  size: 20,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Text _coordinates(AppLocalizations l10n, double latitude, double longitude) {
    final format = NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: 3,
    );
    return Text(
      '${format.format(latitude.abs())}° ${latitude >= 0 ? l10n.compassNorth : l10n.compassSouth}'
      ' · ${format.format(longitude.abs())}° ${longitude >= 0 ? l10n.compassEast : l10n.compassWest}',
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    );
  }
}

class EditLocationScreen extends ConsumerStatefulWidget {
  const EditLocationScreen({super.key, required this.findId, this.initial});

  final String findId;
  final LatLng? initial;

  @override
  ConsumerState<EditLocationScreen> createState() => _EditLocationScreenState();
}

class _EditLocationScreenState extends ConsumerState<EditLocationScreen> {
  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      Future<void>.microtask(() {
        if (!mounted) return;
        ref.read(recordControllerProvider.notifier).setPin(initial);
      });
    }
  }

  Future<void> _confirm(bool skipLocation) async {
    final draft = ref.read(recordControllerProvider);
    final repo = ref.read(findRepositoryProvider);
    if (skipLocation || draft.pin == null) {
      await repo.clearLocation(widget.findId);
      return;
    }
    String? spotId;
    final geometry = draft.locationGeometry;
    if (geometry != null) {
      spotId = (await ref.read(spotRepositoryProvider).upsert(geometry))
          .spot
          .id;
    }
    await repo.updateLocation(
      widget.findId,
      latitude: draft.pin!.latitude,
      longitude: draft.pin!.longitude,
      spotId: spotId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: RecordStepLocation(
          onCancel: () => Navigator.of(context).maybePop(),
          onSaved: () => Navigator.of(context).maybePop(),
          onConfirm: _confirm,
          saveLabel: l10n.harvestSave,
        ),
      ),
    );
  }
}
