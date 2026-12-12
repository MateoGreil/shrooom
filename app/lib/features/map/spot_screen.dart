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
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../harvest/harvest_screen.dart';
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
      (sum, entry) => sum + (entry.find.quantity ?? 1),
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
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const ShroomIcon('chevron-left', size: 22),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _openEditSheet(context, ref, spot),
                  child: Text(l10n.harvestEdit),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              spot.spot.name ?? _labelForSpot(spot, harvests, species, l10n).$1,
              style: Theme.of(context).textTheme.headlineSmall,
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
                count: harvests[i].find.quantity ?? 1,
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
                  label: _labelForSpot(nearby[i].$1, finds, species, l10n),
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

  (String, Color) _labelForSpot(
    SpotWithParts spot,
    List<FindWithDetails> finds,
    List<SpeciesEntry> species,
    AppLocalizations l10n,
  ) {
    final counts = <String, int>{};
    for (final entry in finds) {
      if (entry.find.spotId != spot.spot.id) continue;
      counts[entry.find.speciesId] = (counts[entry.find.speciesId] ?? 0) + 1;
    }
    String? dominantId;
    var best = 0;
    counts.forEach((speciesId, count) {
      if (count > best) {
        dominantId = speciesId;
        best = count;
      }
    });
    for (final entry in species) {
      if (entry.id == dominantId) {
        return (entry.name, SpotPalette.colorFor(entry.id, species));
      }
    }
    return (spot.spot.name ?? l10n.spotPageTitle, AppColors.muted);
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
    if (edit.name != spot.spot.name) {
      await ref.read(spotRepositoryProvider).rename(spot.spot.id, edit.name);
    }
  }
}

class SpotEdit {
  const SpotEdit({required this.name, this.deleted = false});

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
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.spotDelete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pop(
        context,
        SpotEdit(name: _nameController.text, deleted: true),
      );
    }
  }

  void _save() {
    Navigator.pop(context, SpotEdit(name: _nameController.text));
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
  final (String, Color) label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FindCard(
      leading: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: label.$2, shape: BoxShape.circle),
      ),
      speciesName: label.$1,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatDistance(nearby.$2),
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

  String _formatDistance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
}
