import 'package:shrooom/data/catalog/catalog_model.dart';

CatalogSpecies testCatalogSpecies(
  String id,
  String scientificName,
  String displayName,
) => CatalogSpecies(
  id: id,
  scientificName: scientificName,
  name: CatalogNames(fr: displayName),
  aliases: const [],
  edibility: CatalogEdibility.unknown,
  ecology: const [],
  season: const [],
);

final fixtureCepe = testCatalogSpecies(
  'boletus-edulis',
  'Boletus edulis',
  'Cèpe de Bordeaux',
);
final fixtureGirolle = testCatalogSpecies(
  'cantharellus-cibarius',
  'Cantharellus cibarius',
  'Girolle',
);
final fixtureChanterelle = testCatalogSpecies(
  'craterellus-tubaeformis',
  'Craterellus tubaeformis',
  'Chanterelle',
);
final fixturePleurote = testCatalogSpecies(
  'pleurotus-ostreatus',
  'Pleurotus ostreatus',
  'Pleurote',
);

final fixtureCatalog = List<CatalogSpecies>.unmodifiable([
  fixtureCepe,
  fixtureGirolle,
  fixtureChanterelle,
]);
