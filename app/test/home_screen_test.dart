import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/features/home/home_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

import 'support/catalog_fixtures.dart';
import 'support/widget_test_support.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Directory tmpDir;

  setUp(() {
    db = openTestDatabase();
    tmpDir = Directory.systemTemp.createTempSync('shrooom-home-test');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
  });

  Widget wrapApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('fr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );
  }

  Future<void> pumpHome(WidgetTester tester) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
        ],
        child: wrapApp(const HomeScreen()),
      ),
    );
  }

  testWidgets('greeting, record CTA and empty state when nothing today', (
    tester,
  ) async {
    await pumpHome(tester);
    await tester.pumpAndSettle();

    expect(find.text('Shrooom'), findsOneWidget);
    expect(find.text('Bonjour'), findsOneWidget);
    expect(find.text('Enregistrer un champignon'), findsOneWidget);
    expect(
      find.text('Aucune récolte aujourd’hui — partez vous promener\u00a0!'),
      findsOneWidget,
    );
    expect(find.text("Aujourd'hui"), findsNothing);

    await closeTestApp(tester, db);
  });

  testWidgets('settings opens the backup and restore screen', (tester) async {
    await pumpHome(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ouvrir les données et les sauvegardes'));
    await tester.pumpAndSettle();

    expect(find.text('Données'), findsOneWidget);
    expect(find.text('Exporter une sauvegarde'), findsOneWidget);
    expect(find.text('Importer une sauvegarde'), findsOneWidget);

    await closeTestApp(tester, db);
  });

  testWidgets('today find shows card, count and +1 increments quantity', (
    tester,
  ) async {
    final speciesRepo = SpeciesRepository(db);
    final species = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
    await FindRepository(db, PhotoStore(tmpDir), speciesRepo).save(
      FindDraft(speciesId: species.id, quantity: 1, foundAt: DateTime.now()),
    );

    await pumpHome(tester);
    await tester.pumpAndSettle();

    expect(find.text("Aujourd'hui"), findsOneWidget);
    expect(find.text('1 champignon'), findsOneWidget);
    expect(find.text(fixtureCepe.displayName), findsOneWidget);
    expect(find.text('×1'), findsOneWidget);
    expect(
      find.text('Aucune récolte aujourd’hui — partez vous promener\u00a0!'),
      findsNothing,
    );

    await tester.tap(find.text('+1'));
    await tester.pumpAndSettle();

    expect(find.text('×2'), findsOneWidget);
    expect(find.text('2 champignons'), findsOneWidget);

    await closeTestApp(tester, db);
  });

  testWidgets(
    'the record CTA stays anchored above the tab bar with a long list',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        final speciesRepo = SpeciesRepository(db);
        final findRepo = FindRepository(db, PhotoStore(tmpDir), speciesRepo);
        final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
        for (var i = 0; i < 10; i++) {
          await findRepo.save(
            FindDraft(
              speciesId: cepe.id,
              quantity: 2,
              foundAt: DateTime.now().subtract(Duration(minutes: i + 1)),
            ),
          );
        }
      });

      await pumpHome(tester);
      await tester.pumpAndSettle();

      final cta = find.text('Enregistrer un champignon');
      final ctaRect = tester.getRect(cta);
      final tabBarRect = tester.getRect(find.byType(ShroomTabBar));
      expect(
        ctaRect.bottom,
        lessThan(tabBarRect.top),
        reason: 'le CTA reste au-dessus de la barre d\'onglets',
      );
      expect(
        ctaRect.top,
        greaterThan(460),
        reason: 'le CTA reste ancré en bas même avec une liste longue',
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(
        cta,
        findsOneWidget,
        reason: 'le CTA reste visible après un scroll',
      );

      await closeTestApp(tester, db);
    },
  );

  testWidgets('a find from another day does not appear today', (tester) async {
    final speciesRepo = SpeciesRepository(db);
    final species = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
    await FindRepository(db, PhotoStore(tmpDir), speciesRepo).save(
      FindDraft(
        speciesId: species.id,
        quantity: 2,
        foundAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
    );

    await pumpHome(tester);
    await tester.pumpAndSettle();

    expect(find.text(fixtureGirolle.displayName), findsNothing);
    expect(
      find.text('Aucune récolte aujourd’hui — partez vous promener\u00a0!'),
      findsOneWidget,
    );

    await closeTestApp(tester, db);
  });
}
