import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
          catalogIndexProvider.overrideWith((ref) async => _catalogue),
          speciesSheetProvider('amanita-phalloides')
              .overrideWith((ref) async => _deadlySheet(photos)),
          currentMonthProvider.overrideWithValue(7),
        ],
        child: DefaultAssetBundle(
          bundle: _PhotoFixtureBundle(),
          child: const ShrooomApp(),
        ),
      ),
    );
    await tester.tap(find.text('Champignons'));
    await tester.pumpAndSettle();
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
      await tester.tap(find.widgetWithText(FilterChip, 'De saison'));
      await tester.pumpAndSettle();
      expect(find.text('Amanite phalloïde'), findsOneWidget);
      expect(find.text('Cèpe de Bordeaux'), findsNothing);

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
      final asset = (displayedImage.image as ResizeImage).imageProvider;
      expect(
        asset,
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
