import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/features/harvest/harvest_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/find_card.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'page récolte : affiche espèce et date, édition change la quantité',
    (tester) async {
      final db = AppDatabase.forTesting(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      final tmpDir = Directory.systemTemp.createTempSync('shrooom-harvest');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      late String findId;
      await tester.runAsync(() async {
        final store = PhotoStore(tmpDir);
        final speciesRepo = SpeciesRepository(db);
        final findRepo = FindRepository(db, store, SpeciesRepository(db));
        final girolle = await speciesRepo.getOrCreateByName('Girolle');
        final saved = await findRepo.save(
          FindDraft(
            speciesId: girolle.id,
            quantity: 1,
            foundAt: DateTime(2026, 10, 14, 9, 30),
          ),
        );
        findId = saved.id;
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            photoStoreDirProvider.overrideWithValue(tmpDir),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              ...AppLocalizations.localizationsDelegates,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light(),
            home: HarvestScreen(findId: findId),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Girolle'), findsOneWidget);
      expect(find.bySemanticsLabel('Uncertain identification'), findsNothing);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(CountChip, '×2'),
        findsOneWidget,
        reason: 'la quantité éditée s’applique à chaud',
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await db.close();
    },
  );

  testWidgets(
    'page récolte : pas de débordement en français à 360 dp avec chips',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = AppDatabase.forTesting(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      final tmpDir = Directory.systemTemp.createTempSync('shrooom-harvest-fr');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      late String findId;
      await tester.runAsync(() async {
        final speciesRepo = SpeciesRepository(db);
        final findRepo = FindRepository(db, PhotoStore(tmpDir), speciesRepo);
        final girolle = await speciesRepo.getOrCreateByName('Girolle');
        final saved = await findRepo.save(
          FindDraft(
            speciesId: girolle.id,
            quantity: 12,
            uncertain: true,
            foundAt: DateTime(2026, 10, 14, 9, 30),
          ),
        );
        findId = saved.id;
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            photoStoreDirProvider.overrideWithValue(tmpDir),
          ],
          child: MaterialApp(
            locale: const Locale('fr'),
            localizationsDelegates: const [
              ...AppLocalizations.localizationsDelegates,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light(),
            home: HarvestScreen(findId: findId),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Girolle'), findsOneWidget);
      expect(find.text('×12'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await db.close();
    },
  );

  testWidgets('la date de la récolte peut être modifiée depuis le sheet', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final tmpDir = Directory.systemTemp.createTempSync('shrooom-harvest-date');
    addTearDown(() => tmpDir.deleteSync(recursive: true));

    late String findId;
    await tester.runAsync(() async {
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, PhotoStore(tmpDir), speciesRepo);
      final cepe = await speciesRepo.getOrCreateByName('Cèpe');
      final saved = await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          quantity: 2,
          foundAt: DateTime(2026, 10, 14, 9, 30),
        ),
      );
      findId = saved.id;
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: HarvestScreen(findId: findId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('14 October'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Wed 14 October'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('5 October'),
      findsOneWidget,
      reason: 'la page récolte reflète la nouvelle date',
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('fermer le sheet sans valider ne modifie rien', (tester) async {
    final db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final tmpDir = Directory.systemTemp.createTempSync('shrooom-harvest');
    addTearDown(() => tmpDir.deleteSync(recursive: true));

    late String findId;
    await tester.runAsync(() async {
      final store = PhotoStore(tmpDir);
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, store, speciesRepo);
      final girolle = await speciesRepo.getOrCreateByName('Girolle');
      final chanterelle = await speciesRepo.getOrCreateByName('Chanterelle');
      final first = await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          quantity: 1,
          foundAt: DateTime(2026, 10, 14, 9),
        ),
      );
      await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          quantity: 3,
          foundAt: DateTime(2026, 10, 14, 10),
        ),
      );
      final saved = await findRepo.save(
        FindDraft(
          speciesId: chanterelle.id,
          quantity: 1,
          foundAt: DateTime(2026, 10, 14, 11),
        ),
      );
      findId = first.id;
      expect(saved.speciesId, chanterelle.id);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: HarvestScreen(findId: findId),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Chanterelle');
    await tester.pump();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    final rows = await tester.runAsync(
      () => FindRepository(
        db,
        PhotoStore(tmpDir),
        SpeciesRepository(db),
      ).watchAll().first,
    );
    final finds = rows!.map(
      (f) => (f.find.id, f.species.name, f.find.quantity),
    );
    final edited = finds.where((f) => f.$1 == findId).single;
    expect(edited.$2, 'Girolle');
    expect(edited.$3, 1);
    final species = await tester.runAsync(
      () => db.select(db.speciesTable).get(),
    );
    expect(
      species!.map((s) => s.name),
      unorderedEquals(['Girolle', 'Chanterelle']),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
