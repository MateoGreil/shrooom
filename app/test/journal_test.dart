import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/catalog/catalog_model.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/features/finds/finds_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';

const _girolle = CatalogSpecies(
  id: 'cantharellus-cibarius',
  scientificName: 'Cantharellus cibarius',
  name: CatalogNames(fr: 'Girolle'),
  aliases: [],
  edibility: CatalogEdibility.edible,
  ecology: [],
  season: [],
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Directory tmpDir;

  setUp(() {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    tmpDir = Directory.systemTemp.createTempSync('shrooom-journal');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
  });

  Future<void> showHarvests(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
          catalogIndexProvider.overrideWith((ref) async => const [_girolle]),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const FindsScreen(),
        ),
      ),
    );
    await tester.tap(find.text('Récoltes'));
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  }

  testWidgets('Récoltes still shows the empty journal message', (tester) async {
    await showHarvests(tester);
    expect(find.textContaining('Pas encore de récolte.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Récoltes groups personal finds by date and keeps uncertainty', (
    tester,
  ) async {
    final repo = FindRepository(db, PhotoStore(tmpDir), SpeciesRepository(db));
    final year = DateTime.now().year;
    await repo.saveWithSpot(
      _girolle,
      null,
      (speciesId, _) => FindDraft(
        speciesId: speciesId,
        quantity: 2,
        foundAt: DateTime(year, 10, 14),
      ),
    );
    await repo.saveWithSpot(
      _girolle,
      null,
      (speciesId, _) => FindDraft(
        speciesId: speciesId,
        uncertain: true,
        foundAt: DateTime(year, 10, 12),
      ),
    );

    await showHarvests(tester);
    expect(find.text('14 octobre'), findsOneWidget);
    expect(find.text('12 octobre'), findsOneWidget);
    expect(find.text('2 champignons'), findsOneWidget);
    expect(find.text('1 champignon'), findsOneWidget);
    expect(
      find.textContaining(RegExp('peut-être', caseSensitive: false)),
      findsOneWidget,
    );
    await close(tester);
  });
}
