import 'package:flutter/material.dart';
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
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/shroom_back_button.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../harvest/harvest_screen.dart';
import '../record/record_controller.dart';
import '../record/record_step_location.dart';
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
                  onPressed: () => _openEditSheet(context, ref, spot),
                  child: Text(l10n.actionEdit),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              spotAppearance(
                l10n: l10n,
                spot: spot,
                finds: finds,
                species: species,
              ).label,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 15),
            FindSectionTitle(label: l10n.spotHarvests, count: total),
            const SizedBox(height: 9),
            for (var i = 0; i < harvests.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              FindCard(
                photoFileName: harvests[i].photos.isEmpty
                    ? null
                    : harvests[i].photos.first.fileName,
                speciesName: harvests[i].species.name,
                count: harvests[i].find.count,
                countChip: true,
                uncertain: harvests[i].find.uncertain,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HarvestScreen(findId: harvests[i].find.id),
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
                    finds: finds,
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
    final geometry = edit.geometry;
    if (geometry != null) {
      await ref
          .read(spotRepositoryProvider)
          .replaceGeometry(spot.spot.id, geometry);
    }
  }
}

class SpotEdit {
  const SpotEdit({this.name, this.geometry, this.deleted = false});

  final String? name;
  final SpotGeometry? geometry;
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
  SpotGeometry? _pendingGeometry;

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
    Navigator.pop(
      context,
      SpotEdit(name: _pendingName, geometry: _pendingGeometry),
    );
  }

  Future<bool> _confirmReplaceAllParts() async {
    if (widget.spot.parts.length <= 1) return true;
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

  Future<void> _editShape() async {
    if (!await _confirmReplaceAllParts()) return;
    if (!mounted) return;
    final geometry = await Navigator.of(context).push<SpotGeometry>(
      MaterialPageRoute<SpotGeometry>(
        builder: (_) => SpotShapeScreen(spot: widget.spot),
      ),
    );
    if (geometry == null || !mounted) return;
    setState(() => _pendingGeometry = geometry);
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
            const SizedBox(height: 10),
            _SheetLabel(l10n.spotShapeLabel),
            _ShapeField(
              value: _shapeKindLabel(
                l10n,
                _pendingGeometry ?? widget.spot.parts.first.geometry,
              ),
              onTap: _editShape,
            ),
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

String _shapeKindLabel(AppLocalizations l10n, SpotGeometry geometry) =>
    switch (geometry) {
      SpotPoint() => l10n.locationModePin,
      SpotCircle() => l10n.locationModeCircle,
      SpotArea() => l10n.locationModePolygon,
    };

class _ShapeField extends StatelessWidget {
  const _ShapeField({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).spotShapeLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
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
