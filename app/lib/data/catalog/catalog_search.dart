import 'catalog_model.dart';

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
    buffer.write(_letterByAccent[char] ?? char);
  }
  return buffer.toString();
}

class CatalogQuery {
  const CatalogQuery({this.search = '', this.edibility, this.inSeason = false});

  final String search;
  final CatalogEdibility? edibility;
  final bool inSeason;

  bool get isActive =>
      search.trim().isNotEmpty || edibility != null || inSeason;

  CatalogQuery withSearch(String value) =>
      CatalogQuery(search: value, edibility: edibility, inSeason: inSeason);

  CatalogQuery withEdibility(CatalogEdibility? value) => CatalogQuery(
    search: search,
    edibility: value == edibility ? null : value,
    inSeason: inSeason,
  );

  CatalogQuery withInSeason(bool value) =>
      CatalogQuery(search: search, edibility: edibility, inSeason: value);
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
  int currentMonth,
) {
  final terms = foldText(query.search)
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .toList();
  return [
    for (final entry in species)
      if (_matches(entry, query, currentMonth, terms)) entry,
  ];
}

bool _matches(
  CatalogSpecies entry,
  CatalogQuery query,
  int currentMonth,
  List<String> terms,
) {
  if (query.edibility != null && entry.edibility != query.edibility) {
    return false;
  }
  if (query.inSeason && !entry.season.contains(currentMonth)) return false;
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
