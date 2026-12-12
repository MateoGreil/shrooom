import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/photos/photo_capture.dart';
import '../../data/db/database.dart';
import '../../data/photo_store.dart';
import '../../data/geolocation.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/quantity_stepper.dart';
import '../../shared/widgets/shroom_back_button.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../../core/geometry/geometry_ops.dart';
import '../record/record_controller.dart';
import '../map/spot_screen.dart';
import '../species/species_screen.dart';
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
                const ShroomBackButton(),
                const Spacer(),
                TextButton(
                  onPressed: () => _openEditSheet(context, ref, entry),
                  child: Text(l10n.harvestEdit),
                ),
              ],
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SpeciesScreen(
                    speciesId: entry.species.id,
                    speciesName: entry.species.name,
                  ),
                ),
              ),
              child: Text(
                entry.species.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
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
                if (quantity > 1) CountChip(count: quantity),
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
            if (entry.find.spotId != null) ...[
              FindCard(
                leading: const ShroomIcon(
                  'mushroom',
                  size: 22,
                  color: AppColors.forest,
                ),
                speciesName: l10n.spotPageTitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SpotScreen(spotId: entry.find.spotId!),
                  ),
                ),
                trailing: const ShroomIcon(
                  'chevron-right',
                  size: 20,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 10),
            ],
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
      bottomNavigationBar: ShroomTabBar(
        onTabTap: () =>
            Navigator.of(context).popUntil((route) => route.isFirst),
      ),
    );
  }

  Future<void> _openEditSheet(
    BuildContext context,
    WidgetRef ref,
    FindWithDetails entry,
  ) async {
    final edit = await showModalBottomSheet<HarvestEdit>(
      context: context,
      isScrollControlled: true,
      builder: (_) => HarvestEditSheet(entry: entry),
    );
    if (edit == null || !context.mounted) return;

    final repo = ref.read(findRepositoryProvider);
    if (edit.deleted) {
      await repo.delete(entry.find.id);
      if (context.mounted) Navigator.of(context).maybePop();
      return;
    }
    final newName = edit.speciesName;
    if (newName != null && newName != entry.species.name) {
      await repo.reassignSpecies(entry.find.id, newName);
    }
    await repo.update(
      entry.find.id,
      quantity: edit.quantity,
      uncertain: edit.uncertain,
      foundAt: edit.foundAt,
    );
  }

  Future<void> _addPhoto(BuildContext context, WidgetRef ref) async {
    final source = await pickPhotoSource(context);
    if (source == null || !context.mounted) return;
    try {
      final photo = await capturePhoto(ref.read(photoStoreProvider), source);
      if (photo == null) return;
      await ref
          .read(findRepositoryProvider)
          .addPhoto(
            findId,
            DraftPhoto(
              fileName: p.basename(photo.file.path),
              latitude: photo.latitude,
              longitude: photo.longitude,
              takenAt: photo.takenAt,
            ),
          );
    } on PhotoCaptureFailure {
      if (context.mounted) showPhotoError(context);
    }
  }
}

class HarvestEdit {
  const HarvestEdit({
    required this.quantity,
    required this.uncertain,
    this.speciesName,
    this.foundAt,
    this.deleted = false,
  });

  final int quantity;
  final bool uncertain;
  final String? speciesName;
  final DateTime? foundAt;
  final bool deleted;
}

class HarvestEditSheet extends StatefulWidget {
  const HarvestEditSheet({super.key, required this.entry});

  final FindWithDetails entry;

  @override
  State<HarvestEditSheet> createState() => _HarvestEditSheetState();
}

class _HarvestEditSheetState extends State<HarvestEditSheet> {
  late final _quantity = ValueNotifier<int>(widget.entry.find.quantity ?? 1);
  late final _uncertain = ValueNotifier<bool>(widget.entry.find.uncertain);
  late final _foundAt = ValueNotifier<DateTime>(widget.entry.find.foundAt);
  late final _nameController = TextEditingController(
    text: widget.entry.species.name,
  );

  @override
  void dispose() {
    _quantity.dispose();
    _uncertain.dispose();
    _foundAt.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickFoundAt() async {
    final current = _foundAt.value;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    _foundAt.value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {});
  }

  Future<void> _confirmDelete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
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
    if (confirmed == true && mounted) {
      Navigator.pop(
        context,
        HarvestEdit(
          quantity: _quantity.value,
          uncertain: _uncertain.value,
          deleted: true,
        ),
      );
    }
  }

  void _save() {
    final name = _nameController.text.trim();
    Navigator.pop(
      context,
      HarvestEdit(
        quantity: _quantity.value,
        uncertain: _uncertain.value,
        speciesName: name.isEmpty ? null : name,
        foundAt: _foundAt.value,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.harvestEditTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            _SheetLabel(l10n.harvestSpeciesLabel),
            TextField(controller: _nameController, onSubmitted: (_) => _save()),
            const SizedBox(height: 10),
            _SheetLabel(l10n.harvestDateLabel),
            InkWell(
              onTap: _pickFoundAt,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat(
                          'EEE d MMMM · HH:mm',
                          l10n.localeName,
                        ).format(_foundAt.value),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _SheetLabel(l10n.harvestQuantity),
            Align(
              alignment: Alignment.centerLeft,
              child: ValueListenableBuilder<int>(
                valueListenable: _quantity,
                builder: (context, value, _) => QuantityStepper(
                  value: value,
                  onChanged: (next) => _quantity.value = next,
                ),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.harvestUncertainLabel),
              value: _uncertain.value,
              onChanged: (value) => setState(() => _uncertain.value = value),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: l10n.harvestSave,
                    onPressed: _save,
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: _confirmDelete,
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
    );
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
          child: Image.file(
            file,
            fit: BoxFit.cover,
            cacheWidth: (120 * MediaQuery.devicePixelRatioOf(context)).round(),
          ),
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
  Future<void> _confirm(bool skipLocation) async {
    final draft = ref.read(recordControllerProvider);
    final repo = ref.read(findRepositoryProvider);
    final geometry = skipLocation ? null : draft.locationGeometry;
    final center = geometryCenter(geometry);
    String? spotId;
    if (geometry != null) {
      spotId = (await ref.read(spotRepositoryProvider).upsert(geometry))
          .spot
          .id;
    }
    await repo.updateLocation(
      widget.findId,
      latitude: center?.latitude,
      longitude: center?.longitude,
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
          initialPin: widget.initial,
        ),
      ),
    );
  }
}
