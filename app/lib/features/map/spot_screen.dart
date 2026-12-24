import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show CameraFit;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/geo_utils.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../data/repositories/spot_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_date_format.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/detail_top_bar.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/link_card.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_map.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../catalogue/catalogue_screen.dart';
import '../harvest/harvest_screen.dart';
import '../record/record_controller.dart';
import '../record/record_step_location.dart';
import 'map_focus.dart';
import 'spot_palette.dart';

final spotProvider = StreamProvider.autoDispose.family<SpotWithParts?, String>((
  ref,
  spotId,
) {
  return ref.watch(spotRepositoryProvider).watchById(spotId);
});

class SpotScreen extends ConsumerStatefulWidget {
  const SpotScreen({super.key, required this.spotId});

  final String spotId;

  @override
  ConsumerState<SpotScreen> createState() => _SpotScreenState();
}

class _SpotScreenState extends ConsumerState<SpotScreen> {
  bool _hadSpot = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen<AsyncValue<SpotWithParts?>>(spotProvider(widget.spotId), (
      _,
      next,
    ) {
      if (next.hasValue && next.value == null) {
        _popIfCurrent();
      }
    });
    final spot = ref.watch(spotProvider(widget.spotId)).value;
    if (spot != null) {
      _hadSpot = true;
    } else if (_hadSpot) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _popIfCurrent());
    }
    final finds = ref.watch(findsProvider).value ?? const <FindWithDetails>[];
    final allSpots = ref.watch(spotsProvider).value ?? const <SpotWithParts>[];
    final species = ref.watch(speciesProvider).value ?? const <SpeciesEntry>[];

    if (spot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final harvests = [
      for (final entry in finds)
        if (entry.find.spotId == widget.spotId) entry,
    ]..sort((a, b) => b.find.foundAt.compareTo(a.find.foundAt));
    final total = harvests.fold<int>(
      0,
      (sum, entry) => sum + (entry.find.count),
    );

    final nearby = _nearbySpots(spot, allSpots);
    final appearance = spotAppearance(l10n: l10n, spot: spot, species: species);
    final spotSpecies = speciesById(species, spot.spot.speciesId);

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
            DetailTopBar(
              title: l10n.spotPageTitle,
              trailing: TextButton(
                onPressed: () => _openEditSheet(context, ref, spot),
                child: Text(l10n.actionEdit),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              appearance.label,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 15),
            _SpotPreview(
              spot: spot,
              color: appearance.color,
              onTap: () => showOnMap(
                context,
                ref,
                speciesId: spot.spot.speciesId,
                focus: spotOutline(spot),
              ),
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: l10n.spotEditZone,
              icon: 'zone',
              onPressed: () => _editZone(spot),
            ),
            if (spotSpecies != null) ...[
              const SizedBox(height: 10),
              LinkCard(
                leading: const CardIcon('mushroom'),
                title: l10n.linkSpeciesSheet,
                subtitle: spotSpecies.name,
                onTap: () => openSpeciesSheet(context, spotSpecies.id),
              ),
            ],
            const SizedBox(height: 24),
            FindSectionTitle(label: l10n.spotHarvests, count: total),
            const SizedBox(height: 9),
            for (var i = 0; i < harvests.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              FindCard(
                photoFileName: harvests[i].photos.isEmpty
                    ? null
                    : harvests[i].photos.first.fileName,
                speciesName: harvestDay(context, harvests[i].find.foundAt),
                count: harvests[i].find.count,
                countChip: true,
                uncertain: harvests[i].find.uncertain,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HarvestScreen(
                      findId: harvests[i].find.id,
                      openedFromSpotId: widget.spotId,
                    ),
                  ),
                ),
              ),
            ],
            if (nearby.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                l10n.spotNearby,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 9),
              for (var i = 0; i < nearby.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _NearbySpotRow(
                  nearby: nearby[i],
                  label: spotAppearance(
                    l10n: l10n,
                    spot: nearby[i].$1,
                    species: species,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SpotScreen(spotId: nearby[i].$1.spot.id),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      bottomNavigationBar: ShroomTabBar(
        onTabTap: () =>
            Navigator.of(context).popUntil((route) => route.isFirst),
      ),
    );
  }

  void _popIfCurrent() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) {
      Navigator.of(context).maybePop();
    }
  }

  List<(SpotWithParts, double)> _nearbySpots(
    SpotWithParts origin,
    List<SpotWithParts> all,
  ) {
    final from = _centerOf(origin);
    final others = <(SpotWithParts, double)>[];
    for (final spot in all) {
      if (spot.spot.id == origin.spot.id) continue;
      final center = _centerOf(spot);
      others.add((
        spot,
        distanceMeters(
          from.latitude,
          from.longitude,
          center.latitude,
          center.longitude,
        ),
      ));
    }
    others.sort((a, b) => a.$2.compareTo(b.$2));
    return others.take(4).toList();
  }

  GeoPoint _centerOf(SpotWithParts spot) {
    return boundingBoxCenter(spot.parts.map((part) => part.geometry).toList());
  }

  Future<void> _openEditSheet(
    BuildContext context,
    WidgetRef ref,
    SpotWithParts spot,
  ) async {
    final edit = await showModalBottomSheet<SpotEdit>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SpotEditSheet(spot: spot),
    );
    if (edit == null || !context.mounted) return;

    if (edit.deleted) {
      await ref.read(spotRepositoryProvider).delete(spot.spot.id);
      if (context.mounted) Navigator.of(context).maybePop();
      return;
    }
    final name = edit.name;
    if (name != null && name != spot.spot.name) {
      await ref.read(spotRepositoryProvider).rename(spot.spot.id, name);
    }
  }

  Future<bool> _confirmReplaceAllParts(SpotWithParts spot) async {
    if (spot.parts.length <= 1) return true;
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.spotShapeReplaceTitle),
            content: Text(l10n.spotShapeReplaceConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l10n.actionCancel),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.terraInk,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l10n.spotShapeReplaceAction),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<void> _editZone(SpotWithParts spot) async {
    if (!await _confirmReplaceAllParts(spot) || !mounted) return;
    final geometry = await Navigator.of(context).push<SpotGeometry>(
      MaterialPageRoute<SpotGeometry>(
        builder: (_) => SpotShapeScreen(spot: spot),
      ),
    );
    if (geometry == null || !mounted) return;
    await ref
        .read(spotRepositoryProvider)
        .replaceGeometry(
          spot.spot.id,
          geometry,
          speciesId: spot.spot.speciesId,
        );
  }
}

class _SpotPreview extends StatelessWidget {
  const _SpotPreview({
    required this.spot,
    required this.color,
    required this.onTap,
  });

  final SpotWithParts spot;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final outline = spotOutline(spot);
    final center = boundingBoxCenter(
      spot.parts.map((part) => part.geometry).toList(),
    );
    return Semantics(
      button: true,
      label: l10n.spotSeeOnMap,
      onTap: onTap,
      excludeSemantics: true,
      child: Container(
        height: 190,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              Positioned.fill(
                child: ShroomMap(
                  key: ValueKey(spot.parts.map((part) => part.entry.id).join()),
                  center: toLatLng(center),
                  zoom: 15,
                  interactive: false,
                  initialCameraFit: CameraFit.coordinates(
                    coordinates: [for (final point in outline) toLatLng(point)],
                    padding: const EdgeInsets.all(36),
                    maxZoom: 16,
                  ),
                  spotShapes: [
                    for (final part in spot.parts)
                      SpotShape(geometry: part.geometry, color: color),
                  ],
                ),
              ),
              Positioned.fill(
                child: Material(
                  color: AppColors.clear,
                  child: InkWell(onTap: onTap),
                ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: AppColors.liftShadow,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        const ShroomIcon(
                          'map',
                          size: 16,
                          color: AppColors.forestDeep,
                        ),
                        Text(
                          l10n.spotSeeOnMap,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forestDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SpotEdit {
  const SpotEdit({this.name, this.deleted = false});

  final String? name;
  final bool deleted;
}

class SpotEditSheet extends StatefulWidget {
  const SpotEditSheet({super.key, required this.spot});

  final SpotWithParts spot;

  @override
  State<SpotEditSheet> createState() => _SpotEditSheetState();
}

class _SpotEditSheetState extends State<SpotEditSheet> {
  late final _nameController = TextEditingController(
    text: widget.spot.spot.name ?? '',
  );

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.spotDelete),
        content: Text(l10n.spotDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.terraInk),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.spotDelete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pop(context, const SpotEdit(deleted: true));
    }
  }

  String? get _pendingName =>
      _nameController.text == (widget.spot.spot.name ?? '')
      ? null
      : _nameController.text;

  void _save() {
    Navigator.pop(context, SpotEdit(name: _pendingName));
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
              l10n.spotEditTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            _SheetLabel(l10n.spotRenameLabel),
            TextField(controller: _nameController, onSubmitted: (_) => _save()),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: l10n.actionSave,
                    onPressed: _save,
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: _confirmDelete,
                  child: Text(
                    l10n.spotDelete,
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

class SpotShapeScreen extends ConsumerStatefulWidget {
  const SpotShapeScreen({super.key, required this.spot});

  final SpotWithParts spot;

  @override
  ConsumerState<SpotShapeScreen> createState() => _SpotShapeScreenState();
}

class _SpotShapeScreenState extends ConsumerState<SpotShapeScreen> {
  SpotGeometry? _savedGeometry;

  Future<void> _confirm(bool _) async {
    final geometry = ref.read(recordControllerProvider).locationGeometry;
    if (geometry == null) {
      throw StateError('Cannot save a spot without a shape');
    }
    _savedGeometry = geometry;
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
          onSaved: () => Navigator.of(context).pop(_savedGeometry),
          onConfirm: _confirm,
          saveLabel: l10n.actionSave,
          saveErrorLabel: l10n.spotShapeSaveError,
          title: l10n.spotShapeLabel,
          subtitle: l10n.spotShapeSubtitle,
          initialGeometry: widget.spot.parts.first.geometry,
          editedSpotId: widget.spot.spot.id,
          canRemoveLocation: false,
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class _NearbySpotRow extends StatelessWidget {
  const _NearbySpotRow({
    required this.nearby,
    required this.label,
    required this.onTap,
  });

  final (SpotWithParts, double) nearby;
  final SpotAppearance label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FindCard(
      leading: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: label.color, shape: BoxShape.circle),
      ),
      speciesName: label.label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatDistance(context, nearby.$2),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(width: 8),
          const ShroomIcon('chevron-right', size: 20, color: AppColors.muted),
        ],
      ),
      onTap: onTap,
    );
  }
}
