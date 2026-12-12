import 'catalog_model.dart';
import 'species_status_filter.dart';

const _letterByAccent = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ç': 'c',
  'ñ': 'n',
  'š': 's',
  'ž': 'z',
  'œ': 'oe',
  'æ': 'ae',
};

String foldText(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    if (char == "'" || char == '’') continue;
    buffer.write(_letterByAccent[char] ?? char);
  }
  return buffer.toString();
}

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

String searchTerms(CatalogSpecies species) {
  final parts = [species.scientificName, ...species.aliases];
  final french = species.name.fr;
  if (french != null) parts.add(french);
  return foldText(parts.join(' '));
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
  final haystack = searchTerms(entry);
  return terms.every(haystack.contains);
}

List<CatalogSpecies> sortCatalog(List<CatalogSpecies> species) {
  final sorted = [...species];
  sorted.sort((a, b) {
    final byName = foldText(a.displayName).compareTo(foldText(b.displayName));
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
