import 'catalog_model.dart';
import 'species_status_filter.dart';

export 'catalog_model.dart' show foldText;

final _foldedNamesById = <String, String>{};
final _searchHaystacksById = <String, String>{};

String foldedDisplayName(CatalogSpecies species) =>
    _foldedNamesById[species.id] ??= foldText(species.displayName);

String searchHaystack(CatalogSpecies species) =>
    _searchHaystacksById[species.id] ??= foldText(
      [
        species.scientificName,
        ...species.aliases,
        if (species.name.fr != null) species.name.fr!,
      ].join(' '),
    );

class CatalogQuery {
  const CatalogQuery({
    this.search = '',
    this.edibility,
    this.favoritesOnly = false,
    this.inSeason = false,
  });

  final String search;
  final CatalogEdibility? edibility;
  final bool favoritesOnly;
  final bool inSeason;

  SpeciesStatusFilter get status => SpeciesStatusFilter(
    edibility: edibility,
    favoritesOnly: favoritesOnly,
    inSeason: inSeason,
  );

  bool get isActive => search.trim().isNotEmpty || status.isActive;

  CatalogQuery withSearch(String value) => _copyWith(search: value);

  CatalogQuery withEdibility(CatalogEdibility? value) =>
      _copyWithStatus(status.withEdibility(value));

  CatalogQuery withInSeason(bool value) =>
      _copyWithStatus(status.withInSeason(value));

  CatalogQuery withFavoritesOnly(bool value) =>
      _copyWithStatus(status.withFavoritesOnly(value));

  CatalogQuery _copyWith({String? search}) => CatalogQuery(
    search: search ?? this.search,
    edibility: edibility,
    favoritesOnly: favoritesOnly,
    inSeason: inSeason,
  );

  CatalogQuery _copyWithStatus(SpeciesStatusFilter status) => CatalogQuery(
    search: search,
    edibility: status.edibility,
    favoritesOnly: status.favoritesOnly,
    inSeason: status.inSeason,
  );
}

List<CatalogSpecies> filterCatalog(
  List<CatalogSpecies> species,
  CatalogQuery query,
  int currentMonth, {
  Set<String> favoriteIds = const {},
}) {
  final terms = foldText(query.search)
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .toList();
  final status = query.status;
  return [
    for (final entry in species)
      if (status.matches(entry, currentMonth, favoriteIds: favoriteIds) &&
          _matchesTerms(entry, terms))
        entry,
  ];
}

bool _matchesTerms(CatalogSpecies entry, List<String> terms) {
  if (terms.isEmpty) return true;
  final haystack = searchHaystack(entry);
  return terms.every(haystack.contains);
}

List<CatalogSpecies> sortCatalog(List<CatalogSpecies> species) {
  final sorted = [...species];
  sorted.sort((a, b) {
    final byName = foldedDisplayName(a).compareTo(foldedDisplayName(b));
    return byName != 0 ? byName : a.scientificName.compareTo(b.scientificName);
  });
  return sorted;
}

List<(int, int)> seasonRanges(List<int> months) {
  final ranges = <(int, int)>[];
  for (final month in [...months]..sort()) {
    if (ranges.isNotEmpty && ranges.last.$2 == month - 1) {
      ranges[ranges.length - 1] = (ranges.last.$1, month);
    } else {
      ranges.add((month, month));
    }
  }
  if (ranges.length < 2 || ranges.first.$1 != 1 || ranges.last.$2 != 12) {
    return ranges;
  }
  return [
    (ranges.last.$1, ranges.first.$2),
    ...ranges.sublist(1, ranges.length - 1),
  ];
}
