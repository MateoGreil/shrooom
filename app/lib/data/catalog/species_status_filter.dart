import 'catalog_model.dart';

class SpeciesStatusFilter {
  const SpeciesStatusFilter({
    this.edibility,
    this.favoritesOnly = false,
    this.inSeason = false,
  });

  final CatalogEdibility? edibility;
  final bool favoritesOnly;
  final bool inSeason;

  bool get isActive => edibility != null || favoritesOnly || inSeason;

  SpeciesStatusFilter withEdibility(CatalogEdibility? value) =>
      SpeciesStatusFilter(
        edibility: value == null || value == edibility ? null : value,
        favoritesOnly: favoritesOnly,
        inSeason: inSeason,
      );

  SpeciesStatusFilter withInSeason(bool value) => _copyWith(inSeason: value);

  SpeciesStatusFilter withFavoritesOnly(bool value) =>
      _copyWith(favoritesOnly: value);

  SpeciesStatusFilter _copyWith({
    CatalogEdibility? edibility,
    bool? inSeason,
    bool? favoritesOnly,
  }) => SpeciesStatusFilter(
    edibility: edibility ?? this.edibility,
    inSeason: inSeason ?? this.inSeason,
    favoritesOnly: favoritesOnly ?? this.favoritesOnly,
  );

  bool matches(
    CatalogSpecies species,
    int currentMonth, {
    Set<String> favoriteIds = const {},
  }) {
    if (edibility != null && species.edibility != edibility) return false;
    if (favoritesOnly && !favoriteIds.contains(species.id)) return false;
    if (inSeason && !species.season.contains(currentMonth)) return false;
    return true;
  }
}
