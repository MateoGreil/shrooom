import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog/catalog_model.dart';
import '../../data/catalog/species_status_filter.dart';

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

  SpeciesStatusFilter get status => SpeciesStatusFilter(
    edibility: edibility,
    favoritesOnly: favoritesOnly,
    inSeason: inSeason,
  );

  bool get isActive => speciesId != null || status.isActive;
}

class MapFiltersController extends Notifier<MapFilters> {
  @override
  MapFilters build() => const MapFilters();

  MapFilters _wrap(SpeciesStatusFilter status) => MapFilters(
    speciesId: state.speciesId,
    edibility: status.edibility,
    favoritesOnly: status.favoritesOnly,
    inSeason: status.inSeason,
  );

  void selectSpecies(String? id) => state = MapFilters(
    speciesId: id,
    edibility: state.status.edibility,
    favoritesOnly: state.status.favoritesOnly,
    inSeason: state.status.inSeason,
  );

  void showSpecies(String? id) => state = MapFilters(speciesId: id);

  void selectEdibility(CatalogEdibility? value) =>
      state = _wrap(state.status.withEdibility(value));

  void toggleInSeason() =>
      state = _wrap(state.status.withInSeason(!state.status.inSeason));

  void selectFavoritesOnly(bool value) =>
      state = _wrap(state.status.withFavoritesOnly(value));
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
  final status = filters.status;
  if (!status.isActive) return speciesId == null ? null : {speciesId};
  if (catalog == null) return speciesId == null ? null : {speciesId};
  final allowed = <String>{
    for (final species in catalog)
      if (status.matches(species, month, favoriteIds: favoriteIds)) species.id,
  };
  if (speciesId == null) return allowed;
  return allowed.contains(speciesId) ? {speciesId} : const <String>{};
}

bool speciesAllowed(Set<String>? allowed, Iterable<String> speciesIds) =>
    allowed == null || speciesIds.any(allowed.contains);
