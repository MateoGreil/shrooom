import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog/catalog_model.dart';

class MapFilters {
  const MapFilters({
    this.speciesId,
    this.edibility,
    this.favoritesOnly = false,
    this.inSeason = false,
  });

  final String? speciesId;
  final CatalogEdibility? edibility;
  final bool favoritesOnly;
  final bool inSeason;

  bool get isActive =>
      speciesId != null || edibility != null || favoritesOnly || inSeason;
}

class MapFiltersController extends Notifier<MapFilters> {
  @override
  MapFilters build() => const MapFilters();

  void selectSpecies(String? id) => state = MapFilters(
    speciesId: id,
    edibility: state.edibility,
    favoritesOnly: state.favoritesOnly,
    inSeason: state.inSeason,
  );

  void selectEdibility(CatalogEdibility? value) => state = MapFilters(
    speciesId: state.speciesId,
    edibility: value == null || value == state.edibility ? null : value,
    favoritesOnly: state.favoritesOnly,
    inSeason: state.inSeason,
  );

  void toggleInSeason() => state = _copyWith(inSeason: !state.inSeason);

  void selectFavoritesOnly(bool value) =>
      state = _copyWith(favoritesOnly: value);

  MapFilters _copyWith({bool? inSeason, bool? favoritesOnly}) => MapFilters(
    speciesId: state.speciesId,
    edibility: state.edibility,
    favoritesOnly: favoritesOnly ?? state.favoritesOnly,
    inSeason: inSeason ?? state.inSeason,
  );
}

final mapFiltersProvider = NotifierProvider<MapFiltersController, MapFilters>(
  MapFiltersController.new,
);

Set<String>? allowedSpeciesIds({
  required MapFilters filters,
  required List<CatalogSpecies>? catalog,
  required Set<String> favoriteIds,
  required int month,
}) {
  final speciesId = filters.speciesId;
  final statusActive =
      filters.edibility != null || filters.favoritesOnly || filters.inSeason;
  if (!statusActive) return speciesId == null ? null : {speciesId};
  if (catalog == null) return speciesId == null ? null : {speciesId};
  final allowed = <String>{
    for (final species in catalog)
      if ((filters.edibility == null ||
              species.edibility == filters.edibility) &&
          (!filters.favoritesOnly || favoriteIds.contains(species.id)) &&
          (!filters.inSeason || species.season.contains(month)))
        species.id,
  };
  if (speciesId == null) return allowed;
  return allowed.contains(speciesId) ? {speciesId} : const <String>{};
}

bool speciesAllowed(Set<String>? allowed, Iterable<String> speciesIds) =>
    allowed == null || speciesIds.any(allowed.contains);
