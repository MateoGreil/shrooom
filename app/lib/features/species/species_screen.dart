import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../shared/widgets/app_date_format.dart';
import '../../shared/widgets/detail_top_bar.dart';
import '../../shared/widgets/link_card.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../harvest/harvest_screen.dart';
import '../catalogue/catalogue_screen.dart';
import '../map/map_focus.dart';
import '../record/record_controller.dart';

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
    this.position,
  });

  final DateTime createdAt;
  final String findId;
  final String? fileName;
  final bool uncertain;
  final bool located;
  final GeoPoint? position;
}

bool _isLocated(FindWithDetails entry) =>
    entry.find.spotId != null || _positionOf(entry) != null;

GeoPoint? _positionOf(FindWithDetails entry) {
  final latitude = entry.find.latitude;
  final longitude = entry.find.longitude;
  if (latitude == null || longitude == null) return null;
  return GeoPoint(latitude, longitude);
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
    current.total += entry.find.count;
    if (entry.photos.isEmpty) {
      current.tiles.add(
        _SpeciesTile(
          createdAt: entry.find.createdAt,
          findId: entry.find.id,
          uncertain: entry.find.uncertain,
          located: _isLocated(entry),
          position: _positionOf(entry),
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
            position: _positionOf(entry),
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
    this.showSheetLink = true,
  });

  final String speciesId;
  final String speciesName;
  final bool showSheetLink;

  Future<void> _openMap(
    BuildContext context,
    WidgetRef ref, [
    GeoPoint? focus,
  ]) => showOnMap(
    context,
    ref,
    speciesId: speciesId,
    focus: focus == null ? null : [focus],
  );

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
            DetailTopBar(title: l10n.pageSpeciesHarvests),
            const SizedBox(height: 6),
            Text(currentName, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 15),
            if (showSheetLink) ...[
              LinkCard(
                leading: const CardIcon('mushroom'),
                title: l10n.linkSpeciesSheet,
                subtitle: currentName,
                onTap: () => openSpeciesSheet(context, speciesId),
              ),
              const SizedBox(height: 10),
            ],
            if (finds.any(_isLocated))
              LinkCard(
                leading: const CardIcon(
                  'map',
                  background: AppColors.terraTint,
                  color: AppColors.terraInk,
                ),
                title: l10n.speciesSeeAllFinds,
                onTap: () => _openMap(context, ref),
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
                  onSeeOnMap: () =>
                      _openMap(context, ref, days[i].tiles[index].position),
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
          child: Semantics(
            container: true,
            button: true,
            label: l10n.pageHarvest,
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
                        cacheWidth:
                            (180 * MediaQuery.devicePixelRatioOf(context))
                                .round(),
                      ),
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
        container: true,
        button: true,
        label: label,
        onTap: onTap,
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
