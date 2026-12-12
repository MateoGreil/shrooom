import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/data/catalog/catalog_model.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/main.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

class _NoNetworkHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _NoNetworkHttpClient();
}

class _NoNetworkHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('network disabled in widget tests');
}

class _EmptyCatalog implements CatalogRepository {
  @override
  Future<List<CatalogSpecies>> loadIndex() async => const [];

  @override
  Future<SpeciesSheet> loadSheet(String id) async =>
      throw UnsupportedError('no sheet in an empty catalogue');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  HttpOverrides.global = _NoNetworkHttpOverrides();

  testWidgets('the shell shows three tabs and switches between them', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final tmpDir = Directory.systemTemp.createTempSync('shrooom-photos');
    addTearDown(() => tmpDir.deleteSync(recursive: true));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
          catalogRepositoryProvider.overrideWithValue(_EmptyCatalog()),
        ],
        child: const ShrooomApp(),
      ),
    );

    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Champignons'), findsOneWidget);
    expect(find.text('Carte'), findsOneWidget);
    expect(find.text('Guide'), findsNothing);

    await tester.tap(find.text('Champignons'));
    await tester.pumpAndSettle();
    expect(find.text('Mes champignons'), findsOneWidget);
    expect(find.text('Rechercher un nom…'), findsOneWidget);

    await tester.tap(find.text('Carte'));
    await tester.pumpAndSettle();
    expect(
      find.text('Rechercher une espèce…'),
      findsOneWidget,
      reason: 'the Map tab shows the spots map',
    );

    expect(
      find.byType(ShroomTabBar),
      findsOneWidget,
      reason: 'a single tab bar is visible on the map',
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
