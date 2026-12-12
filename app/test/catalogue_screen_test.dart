import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/data/catalog/catalog_favorites_repository.dart';
import 'package:shrooom/data/catalog/catalog_model.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/main.dart';

class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw UnsupportedError('network disabled in widget tests');
}

class _PhotoFixtureBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(
    key.startsWith('${AssetCatalogRepository.assetRoot}/photos/test-')
        ? 'assets/branding/app-icon-badge.png'
        : key,
  );
}

const _photos = [
  PhotoCredit(
    file: 'photos/test-cover.webp',
    author: 'Archenzo',
    license: 'CC BY-SA 3.0',
    source: 'https://commons.wikimedia.org/wiki/File:Amanita_phalloides_1.JPG',
    modified: true,
  ),
  PhotoCredit(
    file: 'photos/test-detail.webp',
    author: 'Jeanne Martin',
    license: 'CC BY 4.0',
    source: 'https://commons.wikimedia.org/wiki/File:Amanita_detail.JPG',
  ),
];

const _catalogue = [
  CatalogSpecies(
    id: 'amanita-phalloides',
    scientificName: 'Amanita phalloides',
    name: CatalogNames(fr: 'Amanite phalloïde'),
    aliases: ['Oronge verte'],
    edibility: CatalogEdibility.deadly,
    ecology: [],
    season: [7, 8, 9, 10, 11],
    photo: 'photos/test-cover.webp',
  ),
  CatalogSpecies(
    id: 'boletus-edulis',
    scientificName: 'Boletus edulis',
    name: CatalogNames(fr: 'Cèpe de Bordeaux'),
    aliases: ['Cèpe du Périgord'],
    edibility: CatalogEdibility.edible,
    ecology: [],
    season: [8, 9, 10],
  ),
];

SpeciesSheet _deadlySheet(List<PhotoCredit> photos) => SpeciesSheet(
  id: 'amanita-phalloides',
  scientificName: 'Amanita phalloides',
  name: const CatalogNames(fr: 'Amanite phalloïde'),
  edibility: const SpeciesEdibility(
    value: CatalogEdibility.deadly,
    conflict: false,
    flags: [],
    votes: [],
  ),
  ecology: const [],
  texts: const {'description': 'Description de l’amanite phalloïde.'},
  warnings: const [],
  season: const SeasonInfo(
    months: [7, 8, 9, 10, 11],
    region: 'Europe',
    observations: 100,
  ),
  photos: photos,
  frenchWikipedia: const TextSource(
    title: 'Amanite phalloïde',
    url: 'https://fr.wikipedia.org/w/index.php?oldid=1',
  ),
);

SpeciesSheet _formattedSheet({
  required Map<String, Object?> html,
  Map<String, String> text = const {},
  Map<String, Object?> edibility = const {'value': 'deadly', 'conflict': false},
  String? wikiUrl,
}) => SpeciesSheet.fromJson({
  'id': 'amanita-phalloides',
  'scientificName': 'Amanita phalloides',
  'name': {'fr': 'Amanite phalloïde'},
  'edibility': edibility,
  'text': {'fr': text},
  'formattedText': {'fr': html},
  if (wikiUrl != null)
    'sources': {
      'frenchWikipedia': {'title': 'Amanite phalloïde', 'url': wikiUrl},
    },
});

TextStyle? _renderedStyle(String substring) {
  final match = find.textRange.ofSubstring(substring).evaluate().single;
  final offset = match.textRange.start + 1;
  return match.renderObject.text
      .getSpanForPosition(TextPosition(offset: offset))
      ?.style;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  HttpOverrides.global = _NoNetwork();

  late AppDatabase db;
  late Directory tmpDir;

  setUp(() {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    tmpDir = Directory.systemTemp.createTempSync('shrooom-catalogue-test');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
  });

  Future<void> openCatalogue(
    WidgetTester tester, {
    List<PhotoCredit> photos = _photos,
    SpeciesSheet? sheet,
    Future<List<CatalogSpecies>> Function()? loadIndex,
    Stream<Set<String>>? favorites,
    bool showAll = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
          catalogIndexProvider.overrideWith(
            (ref) async => loadIndex?.call() ?? _catalogue,
          ),
          speciesSheetProvider('amanita-phalloides')
              .overrideWith((ref) async => sheet ?? _deadlySheet(photos)),
          currentMonthProvider.overrideWithValue(7),
          if (favorites != null)
            catalogFavoriteIdsProvider.overrideWith((ref) => favorites),
        ],
        child: DefaultAssetBundle(
          bundle: _PhotoFixtureBundle(),
          child: const ShrooomApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Champignons'));
    await tester.pumpAndSettle();
    if (showAll) {
      final favorites = find.widgetWithText(FilterChip, 'Favoris');
      if (tester.widget<FilterChip>(favorites).selected) {
        await tester.tap(favorites);
        await tester.pumpAndSettle();
      }
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  }

  testWidgets(
    'Espèces lists the catalogue rather than entries in the journal',
    (tester) async {
      await db
          .into(db.speciesTable)
          .insert(
            SpeciesTableCompanion.insert(
              id: 'ancienne',
              name: 'Nom libre',
              nameKey: 'nom libre',
            ),
          );
      await openCatalogue(tester);

      expect(find.text('Mes champignons'), findsOneWidget);
      expect(find.text('Espèces'), findsOneWidget);
      expect(find.text('Guide'), findsNothing);
      expect(find.text('2 espèces'), findsOneWidget);
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsOneWidget);
      expect(find.text('Nom libre'), findsNothing);

      await close(tester);
    },
  );

  testWidgets(
    'Espèces opens with the Favoris filter checked when favorites exist',
    (tester) async {
      await db
          .into(db.catalogFavoritesTable)
          .insert(
            CatalogFavoritesTableCompanion.insert(
              speciesId: 'amanita-phalloides',
            ),
          );
      await openCatalogue(tester, showAll: false);
      final favorites = find.widgetWithText(FilterChip, 'Favoris');

      expect(tester.widget<FilterChip>(favorites).selected, isTrue);
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsNothing);

      await tester.tap(favorites);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(favorites).selected, isFalse);
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsOneWidget);

      await tester.tap(find.text('Accueil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Champignons'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(favorites).selected, isTrue);
      expect(find.text('Cèpe de Bordeaux'), findsNothing);

      await close(tester);
    },
  );

  testWidgets(
    'a fresh install without favorites leaves the catalogue unfiltered',
    (tester) async {
      await openCatalogue(tester, showAll: false);

      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Favoris'))
            .selected,
        isFalse,
      );
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsOneWidget);

      await close(tester);
    },
  );

  testWidgets('a failed catalogue load offers a retry that reloads the index', (
    tester,
  ) async {
    var attempts = 0;
    await openCatalogue(
      tester,
      loadIndex: () async {
        attempts += 1;
        if (attempts == 1) {
          throw StateError('catalogue unavailable');
        }
        return _catalogue;
      },
    );

    expect(attempts, 1);
    expect(
      find.text('Le guide des espèces n’a pas pu être chargé.'),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Amanite phalloïde'), findsNothing);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('2 espèces'), findsOneWidget);
    expect(find.text('Amanite phalloïde'), findsOneWidget);
    expect(
      find.text('Le guide des espèces n’a pas pu être chargé.'),
      findsNothing,
    );

    await close(tester);
  });

  testWidgets(
    'list tiles prefer the dedicated thumbnail and fall back to the cover',
    (tester) async {
      await openCatalogue(
        tester,
        loadIndex: () async => const [
          CatalogSpecies(
            id: 'amanita-phalloides',
            scientificName: 'Amanita phalloides',
            name: CatalogNames(fr: 'Amanite phalloïde'),
            aliases: [],
            edibility: CatalogEdibility.deadly,
            ecology: [],
            season: [],
            photo: 'photos/test-cover.webp',
            thumbnail: 'photos/test-cover-thumb.webp',
          ),
          CatalogSpecies(
            id: 'boletus-edulis',
            scientificName: 'Boletus edulis',
            name: CatalogNames(fr: 'Cèpe de Bordeaux'),
            aliases: [],
            edibility: CatalogEdibility.edible,
            ecology: [],
            season: [],
            photo: 'photos/test-detail.webp',
          ),
        ],
      );

      final assets = tester
          .widgetList<Image>(find.byType(Image))
          .map((image) {
            final provider = image.image;
            return provider is ResizeImage ? provider.imageProvider : provider;
          })
          .map((provider) => (provider as AssetImage).assetName)
          .toList();
      expect(assets, [
        '${AssetCatalogRepository.assetRoot}/photos/test-cover-thumb.webp',
        '${AssetCatalogRepository.assetRoot}/photos/test-detail.webp',
      ]);

      await close(tester);
    },
  );

  testWidgets(
    'finds species by alias and supports season and toxicity filters',
    (tester) async {
      tester.view.physicalSize = const Size(1100, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await openCatalogue(tester);
      final searchField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Rechercher un nom…',
      );

      await tester.enterText(searchField, 'cepe perigord');
      await tester.pumpAndSettle();
      expect(find.text('Cèpe de Bordeaux'), findsOneWidget);
      expect(find.text('Amanite phalloïde'), findsNothing);

      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Mortel'));
      await tester.pumpAndSettle();
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsNothing);

      await tester.tap(find.widgetWithText(FilterChip, 'Toutes'));
      await tester.pumpAndSettle();
      final inSeason = find.widgetWithText(FilterChip, 'De saison');
      await tester.scrollUntilVisible(
        inSeason,
        220,
        scrollable: find.ancestor(
          of: find.widgetWithText(FilterChip, 'Toutes'),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(inSeason);
      await tester.pumpAndSettle();
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsNothing);

      await close(tester);
    },
  );

  testWidgets(
    'the search and filters survive switching between Espèces and Récoltes',
    (tester) async {
      tester.view.physicalSize = const Size(1100, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await openCatalogue(tester);
      final searchField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Rechercher un nom…',
      );

      await tester.enterText(searchField, 'cepe');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Mortel'));
      await tester.pumpAndSettle();
      expect(
        find.text('Aucune espèce ne correspond à la recherche.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Récoltes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Espèces'));
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(searchField).controller!.text, 'cepe');
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Mortel'))
            .selected,
        isTrue,
      );
      expect(
        find.text('Aucune espèce ne correspond à la recherche.'),
        findsOneWidget,
      );

      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsNothing);

      await close(tester);
    },
  );

  testWidgets(
    'stars in the list combine with the favorites filter and search',
    (tester) async {
      await openCatalogue(tester, showAll: false);
      final favorites = find.widgetWithText(FilterChip, 'Favoris');

      await tester.tap(favorites);
      await tester.pumpAndSettle();
      expect(find.textContaining('Aucun favori'), findsOneWidget);

      await tester.tap(favorites);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ajouter Amanite phalloïde aux favoris'));
      await tester.pumpAndSettle();
      expect(find.text('Mes champignons'), findsOneWidget);
      expect(
        find.byTooltip('Retirer Amanite phalloïde des favoris'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Ajouter Cèpe de Bordeaux aux favoris'),
        findsOneWidget,
      );

      await tester.tap(favorites);
      await tester.pumpAndSettle();
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsNothing);

      final search = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Rechercher un nom…',
      );
      await tester.enterText(search, 'cepe');
      await tester.pumpAndSettle();
      expect(find.text('Amanite phalloïde'), findsNothing);
      expect(
        find.text('Aucune espèce ne correspond à la recherche.'),
        findsOneWidget,
      );

      await tester.enterText(search, '');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Retirer Amanite phalloïde des favoris'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Aucun favori'), findsOneWidget);

      await close(tester);
    },
  );

  testWidgets('a favorites stream error leaves the star buttons usable', (
    tester,
  ) async {
    await openCatalogue(
      tester,
      favorites: Stream.error(StateError('favorites unavailable')),
    );

    final amanitaStar = find.byWidgetPredicate(
      (widget) =>
          widget is IconButton &&
          widget.tooltip == 'Ajouter Amanite phalloïde aux favoris',
    );
    expect(tester.widget<IconButton>(amanitaStar).onPressed, isNotNull);

    await tester.tap(amanitaStar);
    await tester.pumpAndSettle();
    expect(
      find.text('Impossible de modifier les favoris. Réessayez.'),
      findsNothing,
    );
    expect(
      find.byTooltip('Retirer Amanite phalloïde des favoris'),
      findsNothing,
    );

    await close(tester);
  });

  testWidgets('a favorite added in a sheet updates the catalogue on return', (
    tester,
  ) async {
    await openCatalogue(tester);

    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ajouter Amanite phalloïde aux favoris'));
    await tester.pumpAndSettle();
    expect(
      find.byTooltip('Retirer Amanite phalloïde des favoris'),
      findsOneWidget,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Favoris'));
    await tester.pumpAndSettle();
    expect(find.text('Amanite phalloïde'), findsOneWidget);
    expect(find.text('Cèpe de Bordeaux'), findsNothing);
    expect(
      find.byTooltip('Retirer Amanite phalloïde des favoris'),
      findsOneWidget,
    );

    await close(tester);
  });

  testWidgets('the harvest picker can filter to the same favorites', (
    tester,
  ) async {
    await openCatalogue(tester);
    await tester.tap(find.byTooltip('Ajouter Amanite phalloïde aux favoris'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer un champignon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir une espèce'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Favoris'));
    await tester.pumpAndSettle();
    expect(find.text('Amanite phalloïde'), findsOneWidget);
    expect(find.text('Cèpe de Bordeaux'), findsNothing);
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();
    expect(find.text('Continuer'), findsOneWidget);
    expect(find.text('Amanite phalloïde'), findsOneWidget);

    await close(tester);
  });

  testWidgets(
    'the picker offers an info button that opens the sheet without picking',
    (tester) async {
      await openCatalogue(tester);
      await tester.tap(find.text('Accueil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer un champignon'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choisir une espèce'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Voir la fiche de Amanite phalloïde'));
      await tester.pumpAndSettle();
      expect(find.text('MORTEL'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Amanite phalloïde'),
        findsNothing,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Rechercher un nom…'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Amanite phalloïde'),
        findsNothing,
      );

      await tester.tap(find.text('Amanite phalloïde'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(OutlinedButton, 'Amanite phalloïde'),
        findsOneWidget,
      );

      await close(tester);
    },
  );

  testWidgets('a sheet prioritizes the danger and shows the French sources', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openCatalogue(tester);

    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    expect(find.text('MORTEL'), findsOneWidget);
    expect(find.text('Amanita phalloides'), findsOneWidget);
    expect(find.textContaining('juillet à novembre'), findsOneWidget);
    expect(
      find.textContaining('Photo : Archenzo · CC BY-SA 3.0'),
      findsOneWidget,
    );
    expect(find.text('Description de l’amanite phalloïde.'), findsOneWidget);
    expect(
      find.textContaining('Textes adaptés de Wikipédia en français'),
      findsOneWidget,
    );
    expect(find.textContaining('Ne décidez pas de consommer'), findsOneWidget);

    await close(tester);
  });

  testWidgets('a disputed sheet keeps its flags but hides the choice label', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openCatalogue(
      tester,
      sheet: _formattedSheet(
        edibility: const {
          'value': 'disputed',
          'conflict': false,
          'flags': ['requiresCooking', 'choice'],
        },
        html: const {'description': '<p>Une espèce discutée.</p>'},
      ),
    );
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    expect(find.text('DISCUTÉ'), findsOneWidget);
    expect(
      find.textContaining('Consommation crue déconseillée par les sources'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Comestible recherché selon les sources'),
      findsNothing,
    );

    await close(tester);
  });

  testWidgets('an edible sheet shows the choice flag', (tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openCatalogue(
      tester,
      sheet: _formattedSheet(
        edibility: const {
          'value': 'edible',
          'conflict': false,
          'flags': ['choice', 'requiresCooking'],
        },
        html: const {'description': '<p>Une espèce comestible.</p>'},
      ),
    );
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    expect(find.text('COMESTIBLE'), findsOneWidget);
    expect(
      find.textContaining('Comestible recherché selon les sources'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Consommation crue déconseillée par les sources'),
      findsOneWidget,
    );

    await close(tester);
  });

  testWidgets('a sheet renders inline styles and opens only web links', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    final opened = <String>[];
    messenger.setMockMethodCallHandler(launcher, (call) async {
      expect(call.method, 'launch');
      expect(call.arguments['useWebView'], isFalse);
      opened.add(call.arguments['url'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

    await openCatalogue(
      tester,
      sheet: _formattedSheet(
        text: const {'intro': 'Introduction sans mise en forme.'},
        html: const {
          'intro':
              '<p>Une <strong>espèce</strong> du clade <em>Phalloideae</em>. '
              '<a href="https://fr.wikipedia.org/wiki/Amanite">Voir l’article</a> '
              'ou <a href="http://example.org/source">voir la source</a>. '
              '<a href="mailto:info@example.org">Contact</a></p>',
        },
      ),
    );
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    expect(find.text('Introduction sans mise en forme.'), findsNothing);
    expect(_renderedStyle('espèce')?.fontWeight, FontWeight.bold);
    expect(_renderedStyle('Phalloideae')?.fontStyle, FontStyle.italic);
    expect(
      _renderedStyle('Voir l’article')?.decoration,
      TextDecoration.underline,
    );
    expect(
      _renderedStyle('Contact')?.decoration,
      isNot(TextDecoration.underline),
    );
    await tester.tapOnText(find.textRange.ofSubstring('Voir l’article'));
    await tester.tapOnText(find.textRange.ofSubstring('voir la source'));
    await tester.tapOnText(find.textRange.ofSubstring('Contact'));
    await tester.pumpAndSettle();
    expect(opened, [
      'https://fr.wikipedia.org/wiki/Amanite',
      'http://example.org/source',
    ]);

    await close(tester);
  });

  testWidgets('a sheet falls back per role and shows rich-only references', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openCatalogue(
      tester,
      sheet: _formattedSheet(
        text: const {
          'description': ' Premier paragraphe. \n\n Second paragraphe. ',
          'habitat': 'En forêt de feuillus.',
          'edibility': 'Ne se consomme pas.',
        },
        html: const {
          'description': null,
          'habitat': ' \n ',
          'references':
              '<ol start="3"><li>Atlas mycologique</li>'
              '<li>Inventaire des forêts</li></ol>',
        },
      ),
    );
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    expect(find.text('Premier paragraphe.'), findsOneWidget);
    expect(find.text('Second paragraphe.'), findsOneWidget);
    expect(find.text('En forêt de feuillus.'), findsOneWidget);
    expect(find.text('Ne se consomme pas.'), findsOneWidget);
    expect(find.text('Références'), findsOneWidget);
    expect(find.text('Atlas mycologique', findRichText: true), findsNothing);

    await tester.tap(find.text('Références'));
    await tester.pumpAndSettle();

    expect(find.text('Atlas mycologique', findRichText: true), findsOneWidget);
    expect(
      find.text('Inventaire des forêts', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining(RegExp(r'^3\.\s*$'), findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining(RegExp(r'^4\.\s*$'), findRichText: true),
      findsOneWidget,
    );

    await close(tester);
  });

  testWidgets('a citation marker expands the references section in place', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const revisionUrl = 'https://fr.wikipedia.org/w/index.php?oldid=1';
    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    final opened = <String>[];
    messenger.setMockMethodCallHandler(launcher, (call) async {
      opened.add(call.arguments['url'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

    await openCatalogue(
      tester,
      sheet: _formattedSheet(
        wikiUrl: revisionUrl,
        html: const {
          'description':
              '<p>Une amanite mortelle<sup>'
              '<a href="$revisionUrl#cite_note-1">[a]</a></sup>.</p>',
          'references': '<ol><li id="cite_note-1">Kirk, Dictionary of the Fungi.</li></ol>',
        },
      ),
    );
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    expect(find.text('Références'), findsOneWidget);
    expect(
      find.text('Kirk, Dictionary of the Fungi.', findRichText: true),
      findsNothing,
    );

    await tester.tapOnText(find.textRange.ofSubstring('[a]'));
    await tester.pumpAndSettle();

    expect(
      find.text('Kirk, Dictionary of the Fungi.', findRichText: true),
      findsOneWidget,
    );
    expect(opened, isEmpty);

    await close(tester);
  });

  testWidgets('a sheet keeps structured formatting and blocks embedded media', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openCatalogue(
      tester,
      sheet: _formattedSheet(
        html: const {
          'description': '''
<h3>Microscopie</h3>
<p style="background-image: url(https://example.org/background.png)">
  Surface en µm<sup>carrés</sup>, CO<sub>indice</sub>.
  <img src="https://example.org/illustration.png">
</p>
<iframe src="https://example.org/frame">Cadre distant</iframe>
<script>Contenu actif</script>
<table>
  <tr><th colspan="3">Dimensions</th></tr>
  <tr><th rowspan="2">Spores</th><td>Longueur</td><td>12 µm</td></tr>
  <tr><td>Largeur</td><td>8 µm</td></tr>
</table>
''',
        },
      ),
    );
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    final heading = _renderedStyle('Microscopie')!;
    final body = _renderedStyle('Surface')!;
    expect(heading.fontSize, greaterThan(body.fontSize!));
    expect(_renderedStyle('carrés')?.fontSize, lessThan(body.fontSize!));
    expect(_renderedStyle('indice')?.fontSize, lessThan(body.fontSize!));

    Rect bounds(String text) =>
        tester.getRect(find.text(text, findRichText: true));
    expect(bounds('Dimensions').width, greaterThan(bounds('Spores').width));
    expect(bounds('Spores').left, lessThan(bounds('Longueur').left));
    expect(bounds('Longueur').left, bounds('Largeur').left);
    expect(bounds('Longueur').top, lessThan(bounds('Largeur').top));
    expect(bounds('Longueur').left, lessThan(bounds('12 µm').left));

    expect(find.byType(Image), findsNothing);
    expect(
      find.textContaining('Cadre distant', findRichText: true),
      findsNothing,
    );
    expect(
      find.textContaining('Contenu actif', findRichText: true),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).image != null,
      ),
      findsNothing,
    );

    await close(tester);
  });

  testWidgets('swipes and navigates with the displayed photo’s credits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    final opened = <String>[];
    messenger.setMockMethodCallHandler(launcher, (call) async {
      expect(call.method, 'launch');
      opened.add(call.arguments['url'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

    await openCatalogue(tester);
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    Finder galleryButton(String tooltip) => find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == tooltip,
    );
    final gallery = find.byType(PageView);
    final previous = galleryButton('Photo précédente');
    final next = galleryButton('Photo suivante');
    final coverCredit = find.text(
      'Photo : Archenzo · CC BY-SA 3.0 · Wikimedia Commons (redimensionnée)',
    );
    final detailCredit = find.text(
      'Photo : Jeanne Martin · CC BY 4.0 · Wikimedia Commons',
    );

    void expectPhoto(int index) {
      final displayedImage = tester.widget<Image>(
        find
            .descendant(of: gallery, matching: find.byType(Image))
            .hitTestable(),
      );
      expect(displayedImage.fit, BoxFit.contain);
      expect(
        displayedImage.image,
        isA<AssetImage>().having(
          (image) => image.assetName,
          'assetName',
          '${AssetCatalogRepository.assetRoot}/${_photos[index].file}',
        ),
      );
      expect(find.text('Photo ${index + 1} sur 2'), findsOneWidget);
    }

    expectPhoto(0);
    expect(tester.widget<IconButton>(previous).onPressed, isNull);
    expect(coverCredit, findsOneWidget);
    expect(detailCredit, findsNothing);
    await tester.tap(coverCredit);
    await tester.pumpAndSettle();

    await tester.drag(gallery, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expectPhoto(1);
    expect(tester.widget<IconButton>(next).onPressed, isNull);
    expect(coverCredit, findsNothing);
    expect(detailCredit, findsOneWidget);
    await tester.tap(detailCredit);
    await tester.pumpAndSettle();
    expect(opened, _photos.map((photo) => photo.source));

    await tester.tap(previous);
    await tester.pumpAndSettle();
    expectPhoto(0);
    expect(coverCredit, findsOneWidget);

    await tester.tap(next);
    await tester.pumpAndSettle();
    expectPhoto(1);
    expect(detailCredit, findsOneWidget);

    await close(tester);
  });

  testWidgets('one photo is shown without gallery controls', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openCatalogue(tester, photos: [_photos.first]);
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    expect(find.text('Photo 1 sur 1'), findsOneWidget);
    expect(find.textContaining('Photo : Archenzo'), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
    expect(find.byTooltip('Photo précédente'), findsNothing);
    expect(find.byTooltip('Photo suivante'), findsNothing);

    await close(tester);
  });

  testWidgets('a species with no photos retains the placeholder', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openCatalogue(tester, photos: []);
    await tester.tap(find.text('Amanite phalloïde'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Aucune photo disponible'), findsOneWidget);
    expect(find.textContaining('Photo :'), findsNothing);
    expect(find.byType(PageView), findsNothing);
    expect(find.byTooltip('Photo suivante'), findsNothing);

    semantics.dispose();
    await close(tester);
  });
}
