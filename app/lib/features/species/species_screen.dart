import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_date_format.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/shroom_back_button.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../harvest/harvest_screen.dart';
import '../map/map_filters.dart';
import '../record/record_controller.dart';
import '../record/record_draft_guard.dart';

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
    this.located = false,
  });

  final DateTime createdAt;
  final String findId;
  final String? fileName;
  final bool uncertain;
  final bool located;
}

bool _isLocated(FindWithDetails entry) =>
    entry.find.spotId != null ||
    (entry.find.latitude != null && entry.find.longitude != null);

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
    current.total += entry.find.count;
    if (entry.photos.isEmpty) {
      current.tiles.add(
        _SpeciesTile(
          createdAt: entry.find.createdAt,
          findId: entry.find.id,
          uncertain: entry.find.uncertain,
          located: _isLocated(entry),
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
            located: _isLocated(entry),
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

  Future<void> _openMap(BuildContext context, WidgetRef ref) async {
    if (hasDraftInput(ref) && !await confirmDiscardDraft(context, ref)) {
      return;
    }
    if (!context.mounted) return;
    ref.read(mapFiltersProvider.notifier).selectSpecies(speciesId);
    ref.read(tabIndexProvider.notifier).select(2);
    Navigator.of(context).popUntil((route) => route.isFirst);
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
    final draftActive = ref.watch(
      recordControllerProvider.select(
        (draft) => draft.photos.isNotEmpty || draft.hasSpecies,
      ),
    );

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
            const Row(children: [ShroomBackButton()]),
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
            ],
            for (var i = 0; i < days.length; i++) ...[
              SizedBox(height: i == 0 ? 15 : 14),
              FindSectionTitle(
                label: harvestDay(context, days[i].day),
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
      bottomNavigationBar: draftActive
          ? null
          : ShroomTabBar(
              onTabTap: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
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
        if (tile.located)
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
