import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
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

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Directory tmpDir;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tmpDir = await Directory.systemTemp.createTemp('shrooom-home-test');
  });

  tearDown(() async {
    await tmpDir.delete(recursive: true);
  });

  Widget wrapApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.light(),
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

  testWidgets('greeting, record CTA and empty state when nothing today',
      (tester) async {
    await pumpHome(tester);
    await tester.pumpAndSettle();

    expect(find.text('Shrooom'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Record a mushroom'), findsOneWidget);
    expect(find.text('No harvest today — go for a walk!'), findsOneWidget);
    expect(find.text('Today'), findsNothing);

    await db.close();
  });

  testWidgets('today find shows card, count and +1 increments quantity',
      (tester) async {
    final species =
        await SpeciesRepository(db).getOrCreateByName('Cèpe de Bordeaux');
    await FindRepository(db, PhotoStore(tmpDir), SpeciesRepository(db)).save(
      FindDraft(
        speciesId: species.id,
        quantity: 1,
        foundAt: DateTime.now(),
      ),
    );

    await pumpHome(tester);
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('1 mushroom'), findsOneWidget);
    expect(find.text('Cèpe de Bordeaux'), findsOneWidget);
    expect(find.text('×1'), findsOneWidget);
    expect(find.text('No harvest today — go for a walk!'), findsNothing);

    await tester.tap(find.text('+1'));
    await tester.pumpAndSettle();

    expect(find.text('×2'), findsOneWidget);
    expect(find.text('2 mushrooms'), findsOneWidget);

    await db.close();
  });

  testWidgets('a find from another day does not appear today', (tester) async {
    final species = await SpeciesRepository(db).getOrCreateByName('Girolle');
    await FindRepository(db, PhotoStore(tmpDir), SpeciesRepository(db)).save(
      FindDraft(
        speciesId: species.id,
        quantity: 2,
        foundAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
    );

    await pumpHome(tester);
    await tester.pumpAndSettle();

    expect(find.text('Girolle'), findsNothing);
    expect(find.text('No harvest today — go for a walk!'), findsOneWidget);

    await db.close();
  });
}
