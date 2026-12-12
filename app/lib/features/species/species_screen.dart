import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../harvest/harvest_screen.dart';
import '../map/map_screen.dart';

final speciesFindsProvider = StreamProvider.autoDispose
    .family<List<FindWithDetails>, String>(
      (ref, speciesId) =>
          ref.watch(findRepositoryProvider).watchBySpecies(speciesId),
    );

class _SpeciesTile {
  const _SpeciesTile({
    required this.createdAt,
    required this.findId,
    this.fileName,
    this.uncertain = false,
  });

  final DateTime createdAt;
  final String findId;
  final String? fileName;
  final bool uncertain;
}

class _DayPhotos {
  _DayPhotos(this.day);

  final DateTime day;
  final List<_SpeciesTile> tiles = [];
  int total = 0;
}

List<_DayPhotos> _groupedByDay(List<FindWithDetails> finds) {
  final days = <_DayPhotos>[];
  for (final entry in finds) {
    final foundAt = entry.find.foundAt;
    final day = DateTime(foundAt.year, foundAt.month, foundAt.day);
    if (days.isEmpty || days.last.day != day) {
      days.add(_DayPhotos(day));
    }
    final current = days.last;
    current.total += entry.find.quantity ?? 1;
    if (entry.photos.isEmpty) {
      current.tiles.add(
        _SpeciesTile(
          createdAt: entry.find.createdAt,
          findId: entry.find.id,
          uncertain: entry.find.uncertain,
        ),
      );
    } else {
      for (final photo in entry.photos) {
        current.tiles.add(
          _SpeciesTile(
            createdAt: photo.createdAt,
            findId: entry.find.id,
            fileName: photo.fileName,
            uncertain: entry.find.uncertain,
          ),
        );
      }
    }
  }
  for (final day in days) {
    day.tiles.sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }
  return days;
}

class SpeciesScreen extends ConsumerWidget {
  const SpeciesScreen({
    super.key,
    required this.speciesId,
    required this.speciesName,
  });

  final String speciesId;
  final String speciesName;

  static bool _isLocated(FindWithDetails entry) =>
      entry.find.spotId != null ||
      (entry.find.latitude != null && entry.find.longitude != null);

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.speciesDelete),
        content: Text(l10n.speciesDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.terraInk),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.speciesDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(speciesRepositoryProvider).deleteIfUnused(speciesId);
    if (context.mounted) Navigator.of(context).maybePop();
  }

  void _openMap(BuildContext context, WidgetRef ref) {
    ref.read(mapFilterProvider.notifier).set(speciesId);
    ref.read(tabIndexProvider.notifier).select(2);
    Navigator.of(context).pop();
  }

  Future<void> _openRenameDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text:
          ref
              .read(speciesProvider)
              .value
              ?.where((e) => e.id == speciesId)
              .firstOrNull
              ?.name ??
          speciesName,
    );
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.speciesEditTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(l10n.harvestSave),
          ),
        ],
      ),
    );
    final trimmed = newName?.trim();
    if (trimmed == null ||
        trimmed.isEmpty ||
        trimmed ==
            (ref
                    .read(speciesProvider)
                    .value
                    ?.where((e) => e.id == speciesId)
                    .firstOrNull
                    ?.name ??
                speciesName)) {
      return;
    }
    final repo = ref.read(speciesRepositoryProvider);
    final existing = ref.read(speciesProvider).value ?? const <SpeciesEntry>[];
    final clashes = existing.any(
      (entry) =>
          entry.name.toLowerCase() == trimmed.toLowerCase() &&
          entry.id != speciesId,
    );
    if (clashes) {
      if (!context.mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.speciesMergeConfirmTitle),
          content: Text(l10n.speciesMergeConfirmBody(trimmed)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.actionCancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.speciesMergeConfirmAction),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    final effectiveId = await repo.rename(speciesId, trimmed);
    if (!context.mounted) return;
    if (effectiveId != speciesId) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final species = ref
        .watch(speciesProvider)
        .value
        ?.where((e) => e.id == speciesId)
        .firstOrNull;
    final currentName = species?.name ?? speciesName;
    ref.listen(speciesProvider, (_, next) {
      if (next.hasValue && !(next.value ?? []).any((e) => e.id == speciesId)) {
        Navigator.of(context).maybePop();
      }
    });
    final finds =
        ref.watch(speciesFindsProvider(speciesId)).value ??
        const <FindWithDetails>[];
    final days = _groupedByDay(finds);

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
                const _BackButton(),
                const Spacer(),
                TextButton(
                  onPressed: () => _openRenameDialog(context, ref),
                  child: Text(l10n.harvestEdit),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Text(currentName, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 15),
            if (finds.any(_isLocated))
              FindCard(
                leading: const _LocationIcon(),
                speciesName: l10n.speciesSeeAllFinds,
                onTap: () => _openMap(context, ref),
                trailing: const ShroomIcon(
                  'chevron-right',
                  size: 20,
                  color: AppColors.muted,
                ),
              ),
            if (days.isEmpty) ...[
              const SizedBox(height: 15),
              Text(
                l10n.speciesNoHarvests,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w400,
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 15),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _confirmDelete(context, ref),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.terraInk,
                  ),
                  child: Text(l10n.speciesDelete),
                ),
              ),
            ],
            for (var i = 0; i < days.length; i++) ...[
              SizedBox(height: i == 0 ? 15 : 14),
              FindSectionTitle(
                label: DateFormat(
                  'd MMMM',
                  l10n.localeName,
                ).format(days[i].day),
                count: days[i].total,
              ),
              const SizedBox(height: 9),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: days[i].tiles.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemBuilder: (context, index) => _PhotoTile(
                  tile: days[i].tiles[index],
                  onSeeOnMap: () => _openMap(context, ref),
                ),
              ),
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
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 44,
      child: InkWell(
        onTap: () => Navigator.maybePop(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              const ShroomIcon(
                'chevron-left',
                size: 19,
                color: AppColors.forest,
              ),
              Text(
                l10n.findsTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationIcon extends StatelessWidget {
  const _LocationIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        color: AppColors.terraTint,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: const Center(
        child: ShroomIcon('pin', size: 20, color: AppColors.terraInk),
      ),
    );
  }
}

class _PhotoTile extends ConsumerWidget {
  const _PhotoTile({required this.tile, required this.onSeeOnMap});

  final _SpeciesTile tile;
  final VoidCallback onSeeOnMap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final photoStore = ref.watch(photoStoreProvider);
    final photo = tile.fileName == null
        ? null
        : photoStore.permanentFile(tile.fileName!);

    return Stack(
      children: [
        Positioned.fill(
          child: Material(
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            child: InkWell(
              onTap: () => _openHarvest(context),
              child: photo == null
                  ? Container(
                      color: AppColors.surfaceAlt,
                      alignment: Alignment.center,
                      child: const ShroomIcon(
                        'mushroom',
                        size: 32,
                        color: AppColors.muted,
                      ),
                    )
                  : Image.file(
                      photo,
                      fit: BoxFit.cover,
                      cacheWidth: (180 * MediaQuery.devicePixelRatioOf(context))
                          .round(),
                    ),
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: _MapPinButton(
            label: l10n.semanticsSeeFindOnMap,
            onTap: onSeeOnMap,
          ),
        ),
        if (tile.uncertain)
          Positioned(
            top: 8,
            left: 8,
            child: _UncertainBadge(label: l10n.findsUncertainChip),
          ),
      ],
    );
  }

  void _openHarvest(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HarvestScreen(findId: tile.findId),
      ),
    );
  }
}

class _UncertainBadge extends StatelessWidget {
  const _UncertainBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.terraTint,
          border: Border.all(color: AppColors.terraInk, width: 1),
        ),
        alignment: Alignment.center,
        child: Text(
          '?',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.terraInk,
          ),
        ),
      ),
    );
  }
}

class _MapPinButton extends StatelessWidget {
  const _MapPinButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        boxShadow: AppColors.liftShadow,
      ),
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: ShroomIcon('pin', size: 20, color: AppColors.forest),
            ),
          ),
        ),
      ),
    );
  }
}
