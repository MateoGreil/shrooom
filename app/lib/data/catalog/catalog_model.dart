enum CatalogEdibility { edible, poisonous, deadly, disputed, unknown }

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

enum CatalogEcology { mycorrhizal, saprotrophic, parasitic }

List<String> _strings(Map<String, dynamic> json, String key) => [
  for (final value in json[key] as List? ?? const []) value as String,
];

List<CatalogEcology> _ecology(Map<String, dynamic> json) => [
  for (final value in _strings(json, 'ecology'))
    CatalogEcology.values.byName(value),
];

class CatalogNames {
  const CatalogNames({this.fr});

  final String? fr;

  factory CatalogNames.fromJson(Map<String, dynamic> json) =>
      CatalogNames(fr: json['fr'] as String?);

  String displayName(String scientificName) {
    final commonName = fr?.trim();
    if (commonName == null ||
        commonName.isEmpty ||
        commonName.toLowerCase() == scientificName.toLowerCase()) {
      return scientificName;
    }
    return commonName;
  }
}

class CatalogSpecies {
  const CatalogSpecies({
    required this.id,
    required this.scientificName,
    required this.name,
    required this.aliases,
    required this.edibility,
    required this.ecology,
    required this.season,
    this.photo,
    this.thumbnail,
  });

  final String id;
  final String? photo;
  final String? thumbnail;
  final String scientificName;
  final CatalogNames name;
  final List<String> aliases;
  final CatalogEdibility edibility;
  final List<CatalogEcology> ecology;
  final List<int> season;

  factory CatalogSpecies.fromJson(Map<String, dynamic> json) => CatalogSpecies(
    id: json['id'] as String,
    scientificName: json['scientificName'] as String,
    name: CatalogNames.fromJson(json['name'] as Map<String, dynamic>? ?? {}),
    aliases: _strings(json, 'aliases'),
    edibility: CatalogEdibility.values.byName(json['edibility'] as String),
    ecology: _ecology(json),
    season: [
      for (final month in json['season'] as List? ?? const []) month as int,
    ],
    photo: json['photo'] as String?,
    thumbnail: json['thumbnail'] as String?,
  );

  String get displayName => name.displayName(scientificName);
}

class EdibilityVote {
  const EdibilityVote({
    required this.source,
    required this.value,
    this.statement,
    this.references = const [],
  });

  final String source;
  final String value;
  final String? statement;
  final List<String> references;

  factory EdibilityVote.fromJson(Map<String, dynamic> json) => EdibilityVote(
    source: json['source'] as String,
    value: json['value'] as String,
    statement: json['statement'] as String?,
    references: _strings(json, 'references'),
  );

  String? get sourceUrl {
    if (source == 'wikidata:P789') {
      final item = statement?.split(r'$').first;
      if (item != null && RegExp(r'^Q\d+$').hasMatch(item)) {
        return 'https://www.wikidata.org/wiki/$item#P789';
      }
    }
    return references
        .where((reference) => reference.startsWith('https://'))
        .firstOrNull;
  }
}

class SpeciesEdibility {
  const SpeciesEdibility({
    required this.value,
    required this.conflict,
    required this.flags,
    required this.votes,
  });

  final CatalogEdibility value;
  final bool conflict;
  final List<String> flags;
  final List<EdibilityVote> votes;

  factory SpeciesEdibility.fromJson(Map<String, dynamic> json) =>
      SpeciesEdibility(
        value: CatalogEdibility.values.byName(json['value'] as String),
        conflict: json['conflict'] as bool,
        flags: _strings(json, 'flags'),
        votes: [
          for (final vote in json['votes'] as List? ?? const [])
            EdibilityVote.fromJson(vote as Map<String, dynamic>),
        ],
      );
}

class SeasonInfo {
  const SeasonInfo({
    required this.months,
    required this.region,
    required this.observations,
  });

  final List<int> months;
  final String region;
  final int observations;

  factory SeasonInfo.fromJson(Map<String, dynamic> json) => SeasonInfo(
    months: [for (final month in json['months'] as List) month as int],
    region: json['region'] as String,
    observations:
        (json['observations'] as Map<String, dynamic>)['total'] as int,
  );
}

class PhotoCredit {
  const PhotoCredit({
    required this.file,
    required this.author,
    required this.license,
    required this.source,
    this.licenseUrl,
    this.selectedBy,
    this.modified = false,
  });

  final String file;
  final String source;
  final String author;
  final String license;
  final String? licenseUrl;
  final String? selectedBy;
  final bool modified;

  factory PhotoCredit.fromJson(Map<String, dynamic> json) => PhotoCredit(
    file: json['file'] as String,
    author: json['author'] as String,
    license: json['license'] as String,
    licenseUrl: json['licenseUrl'] as String?,
    source: json['source'] as String,
    selectedBy: json['selectedBy'] as String?,
    modified: json['modified'] as bool? ?? false,
  );
}

class TextSource {
  const TextSource({required this.title, required this.url});

  final String title;
  final String url;

  factory TextSource.fromJson(Map<String, dynamic> json) =>
      TextSource(title: json['title'] as String, url: json['url'] as String);
}

class SpeciesSheet {
  const SpeciesSheet({
    required this.id,
    required this.scientificName,
    required this.name,
    required this.edibility,
    required this.ecology,
    required this.texts,
    required this.warnings,
    this.scientificNameAuthorship,
    this.family,
    this.season,
    this.photos = const [],
    this.frenchWikipedia,
    this.formattedTexts = const {},
  });

  final String id;
  final String scientificName;
  final String? scientificNameAuthorship;
  final String? family;
  final CatalogNames name;
  final SpeciesEdibility edibility;
  final List<CatalogEcology> ecology;
  final SeasonInfo? season;
  final List<PhotoCredit> photos;
  final TextSource? frenchWikipedia;
  final List<String> warnings;
  final Map<String, String> texts;
  final Map<String, String> formattedTexts;

  static const textRoles = [
    'intro',
    'description',
    'habitat',
    'edibility',
    'lookalikes',
    'references',
  ];

  factory SpeciesSheet.fromJson(Map<String, dynamic> json) {
    final sources = json['sources'] as Map<String, dynamic>? ?? {};
    final quality = json['quality'] as Map<String, dynamic>? ?? {};
    final texts = json['text'] as Map<String, dynamic>? ?? {};
    final formattedText = json['formattedText'] as Map<String, dynamic>?;
    final formattedFrench = formattedText?['fr'] as Map<String, dynamic>?;
    final photos = json['photos'] as List<dynamic>?;
    final legacyPhoto = json['photo'] as Map<String, dynamic>?;
    return SpeciesSheet(
      id: json['id'] as String,
      scientificName: json['scientificName'] as String,
      scientificNameAuthorship: json['scientificNameAuthorship'] as String?,
      family: json['family'] as String?,
      name: CatalogNames.fromJson(json['name'] as Map<String, dynamic>? ?? {}),
      edibility: SpeciesEdibility.fromJson(
        json['edibility'] as Map<String, dynamic>,
      ),
      ecology: _ecology(json),
      season: json['season'] == null
          ? null
          : SeasonInfo.fromJson(json['season'] as Map<String, dynamic>),
      photos: List.unmodifiable([
        if (photos != null)
          for (final photo in photos)
            PhotoCredit.fromJson(photo as Map<String, dynamic>)
        else if (legacyPhoto != null)
          PhotoCredit.fromJson(legacyPhoto),
      ]),
      frenchWikipedia: sources['frenchWikipedia'] == null
          ? null
          : TextSource.fromJson(
              sources['frenchWikipedia'] as Map<String, dynamic>,
            ),
      warnings: _strings(quality, 'warnings'),
      texts: Map<String, String>.from(texts['fr'] as Map? ?? const {}),
      formattedTexts: {
        if (formattedFrench != null)
          for (final entry in formattedFrench.entries)
            if (entry.value case final String html) entry.key: html,
      },
    );
  }

  PhotoCredit? get photo => photos.firstOrNull;

  String get displayName => name.displayName(scientificName);
}
