import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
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

const _catalogue = [
  CatalogSpecies(
    id: 'amanita-phalloides',
    scientificName: 'Amanita phalloides',
    name: CatalogNames(fr: 'Amanite phalloïde'),
    aliases: ['Oronge verte'],
    edibility: CatalogEdibility.deadly,
    ecology: [],
    season: [7, 8, 9, 10, 11],
    photo: 'photos/amanita-phalloides.webp',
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

const _deadlySheet = SpeciesSheet(
  id: 'amanita-phalloides',
  scientificName: 'Amanita phalloides',
  name: CatalogNames(fr: 'Amanite phalloïde'),
  edibility: SpeciesEdibility(
    value: CatalogEdibility.deadly,
    conflict: false,
    flags: [],
    votes: [],
  ),
  ecology: [],
  texts: {'description': 'Description de l’amanite phalloïde.'},
  warnings: [],
  season: SeasonInfo(
    months: [7, 8, 9, 10, 11],
    region: 'Europe',
    observations: 100,
  ),
  photo: PhotoCredit(
    file: 'photos/amanita-phalloides.webp',
    author: 'Archenzo',
    license: 'CC BY-SA 3.0',
    source: 'https://commons.wikimedia.org/wiki/File:Amanita_phalloides_1.JPG',
  ),
  frenchWikipedia: TextSource(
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

  Future<void> openCatalogue(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
          catalogIndexProvider.overrideWith((ref) async => _catalogue),
          speciesSheetProvider('amanita-phalloides')
              .overrideWith((ref) async => _deadlySheet),
          currentMonthProvider.overrideWithValue(7),
        ],
        child: const ShrooomApp(),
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
}
