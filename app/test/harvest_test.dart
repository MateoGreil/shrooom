import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/geolocation.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/features/catalogue/catalogue_screen.dart';
import 'package:shrooom/features/harvest/harvest_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/find_card.dart';
import 'package:shrooom/shared/widgets/link_card.dart';

import 'support/catalog_fixtures.dart';
import 'support/widget_test_support.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Directory tmpDir;
  late SpeciesRepository speciesRepo;
  late FindRepository findRepo;

  final initialDate = DateTime(2024, 10, 14, 9, 30);
  final edit = find.text('Modifier');
  final save = find.text('Enregistrer');

  setUp(() {
    db = openTestDatabase();
    tmpDir = Directory.systemTemp.createTempSync('shrooom-harvest');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    speciesRepo = SpeciesRepository(db);
    findRepo = FindRepository(db, PhotoStore(tmpDir), speciesRepo);
  });

  Future<FindEntry> seedHarvest(
    WidgetTester tester, {
    int quantity = 1,
    bool uncertain = false,
  }) async {
    final saved = await tester.runAsync(() async {
      final species = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      return findRepo.save(
        FindDraft(
          speciesId: species.id,
          quantity: quantity,
          uncertain: uncertain,
          foundAt: initialDate,
        ),
      );
    });
    return saved!;
  }

  Future<void> pumpHarvest(WidgetTester tester, String findId) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
          catalogIndexProvider.overrideWith((ref) async => fixtureCatalog),
          currentLocationProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: HarvestScreen(findId: findId),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> chooseChanterelle(WidgetTester tester) async {
    final pickerField = find.widgetWithText(
      OutlinedButton,
      fixtureGirolle.displayName,
    );
    await tester.tap(pickerField);
    await tester.pumpAndSettle();

    final browser = find.byType(CatalogueBrowser);
    await tester.enterText(
      find.descendant(of: browser, matching: find.byType(TextField)),
      'tubaeformis',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(fixtureChanterelle.displayName));
    await tester.pumpAndSettle();

    expect(browser, findsNothing);
    expect(
      find.widgetWithText(OutlinedButton, fixtureChanterelle.displayName),
      findsOneWidget,
    );
  }

  void expectHarvestOf(String speciesName) {
    expect(find.text('Récolte'), findsOneWidget);
    expect(find.text(speciesName), findsNWidgets(2));
    expect(find.widgetWithText(LinkCard, speciesName), findsOneWidget);
  }

  Future<void> expectOnlyGirolleStored(WidgetTester tester) async {
    final species = await tester.runAsync(
      () => db.select(db.speciesTable).get(),
    );
    expect(species!.map((row) => row.id), [fixtureGirolle.id]);
  }

  testWidgets(
    'harvest shows the species and dates in French and can edit quantity',
    (tester) async {
      final harvest = await seedHarvest(tester);
      await pumpHarvest(tester, harvest.id);

      expectHarvestOf(fixtureGirolle.displayName);
      expect(find.text('lundi 14 octobre 2024 · 09:30'), findsOneWidget);
      expect(find.byType(UncertainChip), findsNothing);

      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.tap(find.text('+'));
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(CountChip, '×2'), findsOneWidget);

      await closeTestApp(tester, db);
    },
  );

  testWidgets('French harvest chips fit on a 360 dp screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harvest = await seedHarvest(tester, quantity: 12, uncertain: true);
    await pumpHarvest(tester, harvest.id);

    expectHarvestOf(fixtureGirolle.displayName);
    expect(find.text('×12'), findsOneWidget);
    expect(find.text('PEUT-ÊTRE\u00a0?'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await closeTestApp(tester, db);
  });

  testWidgets('the harvest date can be changed from the edit sheet', (
    tester,
  ) async {
    final harvest = await seedHarvest(tester);
    await pumpHarvest(tester, harvest.id);

    await tester.tap(edit);
    await tester.pumpAndSettle();
    final dateField = find.text('lun. 14 octobre · 09:30');
    final material = MaterialLocalizations.of(tester.element(dateField));
    await tester.tap(dateField);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('5'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(material.okButtonLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(material.okButtonLabel));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('samedi 5 octobre 2024 · 09:30'), findsOneWidget);

    await closeTestApp(tester, db);
  });

  testWidgets('saving the selected catalogue species edits only this harvest', (
    tester,
  ) async {
    final harvest = await seedHarvest(tester);
    final otherHarvest = await seedHarvest(tester, quantity: 3);
    await pumpHarvest(tester, harvest.id);

    await tester.tap(edit);
    await tester.pumpAndSettle();
    await chooseChanterelle(tester);
    await expectOnlyGirolleStored(tester);
    final pending = await tester.runAsync(
      () => findRepo.watchById(harvest.id).first,
    );
    expect(pending!.species.id, fixtureGirolle.id);

    await tester.tap(save);
    await tester.pumpAndSettle();

    expectHarvestOf(fixtureChanterelle.displayName);
    final rows = await tester.runAsync(() => findRepo.watchAll().first);
    expect(
      {for (final row in rows!) row.find.id: row.species.id},
      {harvest.id: fixtureChanterelle.id, otherHarvest.id: fixtureGirolle.id},
    );

    await closeTestApp(tester, db);
  });

  testWidgets(
    'dismissing the edit sheet does not persist the selected species',
    (tester) async {
      final harvest = await seedHarvest(tester);
      await pumpHarvest(tester, harvest.id);

      await tester.tap(edit);
      await tester.pumpAndSettle();
      await chooseChanterelle(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.byType(HarvestEditSheet), findsNothing);
      expectHarvestOf(fixtureGirolle.displayName);
      final saved = await tester.runAsync(
        () => findRepo.watchById(harvest.id).first,
      );
      expect(saved!.find, harvest);
      await expectOnlyGirolleStored(tester);

      await closeTestApp(tester, db);
    },
  );

  testWidgets('the harvest position editor only places a pin', (tester) async {
    final harvest = await seedHarvest(tester);
    await pumpHarvest(tester, harvest.id);

    expect(find.text('Aucune localisation'), findsOneWidget);
    await tester.tap(find.text('Position de la récolte'));
    await tester.pumpAndSettle();

    expect(find.byType(EditLocationScreen), findsOneWidget);
    expect(find.text('Position de la récolte'), findsOneWidget);
    expect(find.text('Repère'), findsNothing);
    expect(find.text('Cercle'), findsNothing);
    expect(find.text('Zone'), findsNothing);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.byType(EditLocationScreen), findsNothing);

    await closeTestApp(tester, db);
  });
}
