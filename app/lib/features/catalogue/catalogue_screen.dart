import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/catalog/catalog_favorites_repository.dart';
import '../../data/catalog/catalog_model.dart';
import '../../data/catalog/catalog_repository.dart';
import '../../data/catalog/catalog_search.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/search_field.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_back_button.dart';
import 'catalog_favorite_button.dart';
import 'edibility_presentation.dart';
import 'species_sheet_screen.dart';

void openSpeciesSheet(BuildContext context, String id) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => SpeciesSheetScreen(id: id)));
}

Future<CatalogSpecies?> pickCatalogSpecies(BuildContext context) {
  return Navigator.of(context).push<CatalogSpecies>(
    MaterialPageRoute(
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ShroomBackButton(
                  label: AppLocalizations.of(context).recordSelectSpecies,
                ),
              ),
              Expanded(
                child: CatalogueBrowser(
                  onSelected: (species) => Navigator.pop(context, species),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class CatalogSpeciesField extends StatelessWidget {
  const CatalogSpeciesField({super.key, this.name, required this.onSelected});

  final String? name;
  final ValueChanged<CatalogSpecies> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      onPressed: () async {
        final species = await pickCatalogSpecies(context);
        if (context.mounted && species != null) onSelected(species);
      },
      child: Row(
        spacing: 8,
        children: [
          Expanded(child: Text(name ?? l10n.recordSelectSpecies)),
          const ShroomIcon('chevron-right', size: 18, color: AppColors.forest),
        ],
      ),
    );
  }
}

class CatalogueFilters extends Notifier<CatalogQuery> {
  @override
  CatalogQuery build() => const CatalogQuery();

  void search(String value) => state = state.withSearch(value);

  void selectEdibility(CatalogEdibility? value) =>
      state = state.withEdibility(value);

  void toggleInSeason() => state = state.withInSeason(!state.inSeason);

  void selectFavoritesOnly(bool value) =>
      state = state.withFavoritesOnly(value);
}

final catalogueFiltersProvider =
    NotifierProvider<CatalogueFilters, CatalogQuery>(CatalogueFilters.new);

class CatalogueBrowser extends ConsumerStatefulWidget {
  const CatalogueBrowser({super.key, this.onSelected});

  final ValueChanged<CatalogSpecies>? onSelected;

  @override
  ConsumerState<CatalogueBrowser> createState() => _CatalogueBrowserState();
}

class _CatalogueBrowserState extends ConsumerState<CatalogueBrowser> {
  late final _searchController = TextEditingController(
    text: ref.read(catalogueFiltersProvider).search,
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(catalogIndexProvider);
    final month = ref.watch(currentMonthProvider);
    final query = ref.watch(catalogueFiltersProvider);
    final favoritesAsync = ref.watch(catalogFavoriteIdsProvider);
    final favoriteIds = favoritesAsync.value ?? const <String>{};
    final filters = ref.read(catalogueFiltersProvider.notifier);
    return Column(
      children: [
        _CatalogueHeader(
          count: index.value?.length,
          searchController: _searchController,
          onSearch: filters.search,
        ),
        _FilterRow(
          query: query,
          onEdibility: filters.selectEdibility,
          onInSeason: filters.toggleInSeason,
          onFavorites: favoritesAsync.isLoading
              ? null
              : filters.selectFavoritesOnly,
        ),
        Expanded(
          child: switch (index) {
            AsyncData(:final value) => _Results(
              species: sortCatalog(
                filterCatalog(value, query, month, favoriteIds: favoriteIds),
              ),
              filtering: query.isActive,
              noFavorites:
                  query.favoritesOnly &&
                  !value.any((species) => favoriteIds.contains(species.id)),
              onSelected: (species) {
                FocusScope.of(context).unfocus();
                final onSelected = widget.onSelected;
                if (onSelected == null) {
                  openSpeciesSheet(context, species.id);
                } else {
                  onSelected(species);
                }
              },
              onInfo: widget.onSelected == null
                  ? null
                  : (species) {
                      FocusScope.of(context).unfocus();
                      openSpeciesSheet(context, species.id);
                    },
            ),
            AsyncError() => const _Message(textKey: _MessageKey.loadError),
            _ => const _Message(textKey: _MessageKey.loading),
          },
        ),
      ],
    );
  }
}

enum _MessageKey { loading, loadError, empty, noFavorites }

class _Message extends ConsumerWidget {
  const _Message({required this.textKey});

  final _MessageKey textKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            switch (textKey) {
              _MessageKey.loading => l10n.catalogueLoading,
              _MessageKey.loadError => l10n.catalogueLoadError,
              _MessageKey.empty => l10n.catalogueEmpty,
              _MessageKey.noFavorites => l10n.catalogueFavoritesEmpty,
            },
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          if (textKey == _MessageKey.loadError) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => ref.invalidate(catalogIndexProvider),
              child: Text(l10n.catalogueRetry),
            ),
          ],
        ],
      ),
    );
  }
}

class _CatalogueHeader extends StatelessWidget {
  const _CatalogueHeader({
    required this.count,
    required this.searchController,
    required this.onSearch,
  });

  final int? count;
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (count case final count?) ...[
            _ResultCount(count: count),
            const SizedBox(height: 8),
          ],
          SearchField(
            controller: searchController,
            hint: l10n.catalogueSearchHint,
            clearLabel: l10n.semanticsClearSearch,
            onChanged: onSearch,
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.query,
    required this.onEdibility,
    required this.onInSeason,
    required this.onFavorites,
  });

  final CatalogQuery query;
  final ValueChanged<CatalogEdibility?> onEdibility;
  final VoidCallback onInSeason;
  final ValueChanged<bool>? onFavorites;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chips = [
      (null, l10n.catalogueFilterAll),
      (CatalogEdibility.edible, l10n.edibilityEdible),
      (CatalogEdibility.poisonous, l10n.edibilityPoisonous),
      (CatalogEdibility.deadly, l10n.edibilityDeadly),
      (CatalogEdibility.disputed, l10n.edibilityDisputed),
      (CatalogEdibility.unknown, l10n.edibilityUnknown),
    ];
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          FilterChip(
            avatar: const Icon(Icons.star_outline_rounded, size: 18),
            label: Text(l10n.catalogueFilterFavorites),
            selected: query.favoritesOnly,
            showCheckmark: false,
            onSelected: onFavorites,
          ),
          const SizedBox(width: 8),
          for (final (edibility, label) in chips) ...[
            FilterChip(
              label: Text(label),
              selected: query.edibility == edibility,
              showCheckmark: false,
              onSelected: (_) => onEdibility(edibility),
            ),
            const SizedBox(width: 8),
          ],
          FilterChip(
            label: Text(l10n.catalogueFilterInSeason),
            selected: query.inSeason,
            showCheckmark: false,
            onSelected: (_) => onInSeason(),
          ),
        ],
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.species,
    required this.filtering,
    required this.noFavorites,
    required this.onSelected,
    this.onInfo,
  });

  final List<CatalogSpecies> species;
  final bool filtering;
  final bool noFavorites;
  final ValueChanged<CatalogSpecies> onSelected;
  final ValueChanged<CatalogSpecies>? onInfo;

  @override
  Widget build(BuildContext context) {
    if (species.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: _Message(
          textKey: noFavorites ? _MessageKey.noFavorites : _MessageKey.empty,
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
      itemCount: species.length + (filtering ? 1 : 0),
      separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 8 : 10),
      itemBuilder: (context, index) {
        if (filtering) {
          if (index == 0) return _ResultCount(count: species.length);
          index -= 1;
        }
        final entry = species[index];
        final onInfo = this.onInfo;
        return _SpeciesTile(
          key: ValueKey(entry.id),
          species: entry,
          onTap: () => onSelected(entry),
          onInfo: onInfo == null ? null : () => onInfo(entry),
        );
      },
    );
  }
}

class _ResultCount extends StatelessWidget {
  const _ResultCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        l10n.speciesCount(count),
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class _SpeciesTile extends StatelessWidget {
  const _SpeciesTile({
    super.key,
    required this.species,
    required this.onTap,
    this.onInfo,
  });

  final CatalogSpecies species;
  final VoidCallback onTap;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shownName = species.displayName;
    final pill = edibilityPillStyle(species.edibility);
    final subtitle = shownName == species.scientificName
        ? null
        : species.scientificName;
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            spacing: 12,
            children: [
              _CatalogThumb(photo: species.photo, thumbnail: species.thumbnail),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      shownName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          color: AppColors.muted,
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: pill.background,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        edibilityLabel(l10n, species.edibility),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: pill.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              CatalogFavoriteButton(
                speciesId: species.id,
                speciesName: shownName,
              ),
              if (onInfo != null)
                IconButton(
                  tooltip: l10n.catalogueViewSheet(shownName),
                  color: AppColors.forest,
                  icon: const Icon(Icons.info_outline_rounded),
                  onPressed: onInfo,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogThumb extends StatelessWidget {
  const _CatalogThumb({this.photo, this.thumbnail});

  final String? photo;
  final String? thumbnail;

  @override
  Widget build(BuildContext context) {
    final source = thumbnail ?? photo;
    if (source == null) return const _MissingThumb();
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.asset(
        '${AssetCatalogRepository.assetRoot}/$source',
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _MissingThumb(),
      ),
    );
  }
}

class _MissingThumb extends StatelessWidget {
  const _MissingThumb();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: const BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      child: const Center(
        child: ShroomIcon('mushroom', size: 24, color: AppColors.muted),
      ),
    );
  }
}
