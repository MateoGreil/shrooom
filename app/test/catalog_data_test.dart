import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/data/catalog/catalog_model.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/catalog/catalog_search.dart';

CatalogSpecies species(
  String id, {
  String? frenchName,
  CatalogEdibility edibility = CatalogEdibility.edible,
  List<String> aliases = const [],
  List<int> season = const [],
}) => CatalogSpecies(
  id: id,
  scientificName: id.replaceAll('-', ' '),
  name: CatalogNames(fr: frenchName),
  aliases: aliases,
  edibility: edibility,
  ecology: const [],
  season: season,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('foldText', () {
    test('lowercases and strips the accents used in French names', () {
      expect(foldText('Cèpe de Bordeàux'), 'cepe de bordeaux');
      expect(foldText('Amanite phalloïde'), 'amanite phalloide');
      expect(foldText('Œuf'), 'oeuf');
    });

    test('strips straight and typographic apostrophes alike', () {
      expect(foldText("L'oronge"), 'loronge');
      expect(foldText('L’oronge'), 'loronge');
      expect(foldText('Cèpe d’été'), 'cepe dete');
      expect(foldText("cèpe d'été"), 'cepe dete');
    });
  });

  group('filterCatalog', () {
    final catalogue = [
      species(
        'amanita-phalloides',
        frenchName: 'Amanite phalloïde',
        aliases: ['Oronge verte'],
        edibility: CatalogEdibility.deadly,
        season: [7, 8, 9, 10, 11],
      ),
      species(
        'boletus-edulis',
        frenchName: 'Cèpe de Bordeaux',
        season: [6, 7, 8, 9, 10],
      ),
      species('boletus-pallidus'),
    ];

    test('an empty query keeps every species', () {
      expect(filterCatalog(catalogue, const CatalogQuery(), 1), catalogue);
    });

    test('search ignores accents and case and matches aliases', () {
      expect(
        filterCatalog(
          catalogue,
          const CatalogQuery(search: 'CEPE'),
          1,
        ).map((entry) => entry.id),
        ['boletus-edulis'],
      );
      expect(
        filterCatalog(
          catalogue,
          const CatalogQuery(search: 'oronge'),
          1,
        ).map((entry) => entry.id),
        ['amanita-phalloides'],
      );
    });

    test('search requires every word to match', () {
      expect(
        filterCatalog(
          catalogue,
          const CatalogQuery(search: 'cepe bordeaux'),
          1,
        ).map((entry) => entry.id),
        ['boletus-edulis'],
      );
      expect(
        filterCatalog(catalogue, const CatalogQuery(search: 'cepe amanite'), 1),
        isEmpty,
      );
    });

    test('search matches names regardless of the apostrophe used', () {
      final summerCepe = [
        species('boletus-aestivus', frenchName: 'Cèpe d’été'),
      ];

      expect(
        filterCatalog(
          summerCepe,
          const CatalogQuery(search: "cèpe d'été"),
          1,
        ).map((entry) => entry.id),
        ['boletus-aestivus'],
      );
      expect(
        filterCatalog(
          summerCepe,
          const CatalogQuery(search: 'cepe d’ete'),
          1,
        ).map((entry) => entry.id),
        ['boletus-aestivus'],
      );
      expect(
        filterCatalog(
          summerCepe,
          const CatalogQuery(search: 'cepe dete'),
          1,
        ).map((entry) => entry.id),
        ['boletus-aestivus'],
      );
    });

    test('the favorites filter combines with all other criteria', () {
      const favorites = {'amanita-phalloides', 'boletus-edulis'};
      final query = const CatalogQuery()
          .withFavoritesOnly(true)
          .withSearch('oronge')
          .withInSeason(true)
          .withEdibility(CatalogEdibility.deadly);

      expect(query.isActive, isTrue);
      expect(
        filterCatalog(
          catalogue,
          query,
          7,
          favoriteIds: favorites,
        ).map((entry) => entry.id),
        ['amanita-phalloides'],
      );
      expect(
        filterCatalog(catalogue, query, 1, favoriteIds: favorites),
        isEmpty,
      );
      expect(filterCatalog(catalogue, query, 7), isEmpty);
      expect(query.withEdibility(null).favoritesOnly, isTrue);
    });

    test('filters by edibility and by the current month', () {
      expect(
        filterCatalog(
          catalogue,
          const CatalogQuery(edibility: CatalogEdibility.deadly),
          1,
        ).map((entry) => entry.id),
        ['amanita-phalloides'],
      );
      expect(
        filterCatalog(
          catalogue,
          const CatalogQuery(inSeason: true),
          7,
        ).map((entry) => entry.id),
        ['amanita-phalloides', 'boletus-edulis'],
      );
      expect(
        filterCatalog(catalogue, const CatalogQuery(inSeason: true), 12),
        isEmpty,
      );
    });
  });

  group('sortCatalog', () {
    test('orders by display name, accents ignored, then scientific name', () {
      final sorted = sortCatalog([
        species('zygo', frenchName: 'Évents'),
        species('amanita', frenchName: 'Amanite'),
        species('boletus', frenchName: 'Bolet'),
      ]);
      expect(sorted.map((entry) => entry.id), ['amanita', 'boletus', 'zygo']);
    });

    test('falls back to the scientific name', () {
      final sorted = sortCatalog([
        species('clitocybe'),
        species('amanita', frenchName: 'Amanite'),
      ]);
      expect(sorted.map((entry) => entry.id), ['amanita', 'clitocybe']);
    });
  });

  group('seasonRanges', () {
    test('groups consecutive months', () {
      expect(seasonRanges([7, 8, 9, 10, 11]), [(7, 11)]);
      expect(seasonRanges([6, 9, 10]), [(6, 6), (9, 10)]);
      expect(seasonRanges([5]), [(5, 5)]);
      expect(seasonRanges([]), isEmpty);
    });

    test('joins a season that continues across the new year', () {
      expect(seasonRanges([10, 11, 12, 1, 2]), [(10, 2)]);
      expect(seasonRanges([12, 1, 6, 7]), [(12, 1), (6, 7)]);
      expect(seasonRanges([1, 2, 3, 11, 12]), [(11, 3)]);
    });
  });

  group('CatalogSpecies', () {
    test('reads the optional thumbnail path', () {
      const entry = {
        'id': 'amanita-phalloides',
        'scientificName': 'Amanita phalloides',
        'name': {'fr': 'Amanite phalloïde'},
        'edibility': 'deadly',
        'photo': 'photos/cover.webp',
      };

      expect(CatalogSpecies.fromJson(entry).thumbnail, isNull);
      expect(
        CatalogSpecies.fromJson({
          ...entry,
          'thumbnail': 'photos/cover-thumb.webp',
        }).thumbnail,
        'photos/cover-thumb.webp',
      );
    });
  });

  group('SpeciesSheet photos', () {
    const base = {
      'id': 'amanita-phalloides',
      'scientificName': 'Amanita phalloides',
      'edibility': {'value': 'deadly', 'conflict': false},
    };
    const cover = {
      'file': 'photos/cover.webp',
      'author': 'Archenzo',
      'license': 'CC BY-SA 3.0',
      'source': 'https://commons.wikimedia.org/wiki/File:Cover.jpg',
    };
    const detail = {
      'file': 'photos/detail.webp',
      'author': 'Jane Doe',
      'license': 'CC BY 4.0',
      'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
      'source': 'https://commons.wikimedia.org/wiki/File:Detail.jpg',
      'selectedBy': 'commons:category',
      'modified': true,
    };

    test('preserves gallery order and reads each photo’s credits', () {
      final sheet = SpeciesSheet.fromJson({
        ...base,
        'photo': detail,
        'photos': [cover, detail],
      });

      expect(sheet.photos.map((photo) => photo.file), [
        'photos/cover.webp',
        'photos/detail.webp',
      ]);
      expect(sheet.photo, same(sheet.photos.first));
      final secondPhoto = sheet.photos.last;
      expect(secondPhoto.author, detail['author']);
      expect(secondPhoto.license, detail['license']);
      expect(secondPhoto.licenseUrl, detail['licenseUrl']);
      expect(secondPhoto.source, detail['source']);
      expect(secondPhoto.selectedBy, detail['selectedBy']);
      expect(secondPhoto.modified, isTrue);
    });

    test('falls back to a legacy single photo when the gallery is missing', () {
      final sheet = SpeciesSheet.fromJson({...base, 'photo': cover});

      expect(sheet.photos, hasLength(1));
      expect(sheet.photo?.file, cover['file']);
      expect(sheet.photo?.modified, isFalse);
    });

    test('supports missing and explicitly empty galleries', () {
      expect(SpeciesSheet.fromJson(base).photos, isEmpty);
      final sheet = SpeciesSheet.fromJson({
        ...base,
        'photo': cover,
        'photos': [],
      });
      expect(sheet.photos, isEmpty);
      expect(sheet.photo, isNull);
    });
  });

  group('bundled catalogue', () {
    const repository = AssetCatalogRepository();

    test('the index and a sheet load from the app assets', () async {
      final index = await repository.loadIndex();
      expect(index, isNotEmpty);
      expect(index.map((entry) => entry.id).toSet().length, index.length);

      final sheet = await repository.loadSheet('amanita-phalloides');
      expect(sheet.scientificName, 'Amanita phalloides');
      expect(sheet.name.fr, 'Amanite phalloïde');
      expect(sheet.edibility.value, CatalogEdibility.deadly);
      expect(sheet.edibility.conflict, isFalse);
      expect(sheet.season?.months, isNotEmpty);
      expect(sheet.texts['description'], isNotEmpty);
      expect(
        sheet.frenchWikipedia?.url,
        startsWith('https://fr.wikipedia.org/'),
      );
      expect(sheet.photo?.license, isNotEmpty);
    });

    test('the shipped excerpts retain the pinned article formatting', () async {
      final sheet = await repository.loadSheet('boletus-reticulatus');
      final intro = sheet.formattedTexts['intro']!;
      final revisionUrl = sheet.frenchWikipedia!.url;

      expect(intro, contains('<i><b>Boletus reticulatus</b></i>'));
      expect(
        intro,
        contains('href="https://fr.wikipedia.org/wiki/Basidiomycota"'),
      );
      expect(
        sheet.formattedTexts.values.join(),
        contains('$revisionUrl#cite_note'),
      );
      expect(sheet.formattedTexts['references'], isNotEmpty);
    });

    test('every sheet and all its photos are bundled', () async {
      final index = await repository.loadIndex();
      final assets = (await AssetManifest.loadFromAssetBundle(rootBundle))
          .listAssets()
          .toSet();
      for (final entry in index) {
        final sheet = await repository.loadSheet(entry.id);
        expect(sheet.id, entry.id);
        expect(sheet.edibility.value, entry.edibility);
        expect(sheet.photo?.file, entry.photo);
        for (final photo in sheet.photos) {
          expect(
            assets,
            contains('${AssetCatalogRepository.assetRoot}/${photo.file}'),
            reason: 'Missing photo asset for ${entry.id}',
          );
        }
      }
    });
  });
}
