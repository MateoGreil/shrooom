import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  HttpOverrides.global = _NoNetworkHttpOverrides();

  testWidgets('le shell affiche 3 onglets et bascule entre eux', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(
            Directory('shrooom-shell-test-photos'),
          ),
        ],
        child: const ShrooomApp(),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Mushrooms'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);

    await tester.tap(find.text('Mushrooms'));
    await tester.pumpAndSettle();
    expect(find.text('Mushrooms placeholder'), findsOneWidget);

    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(
      find.text('Search a place, a species…'),
      findsOneWidget,
      reason: 'l’onglet Carte affiche la carte des spots',
    );

    expect(
      find.byType(ShroomTabBar),
      findsOneWidget,
      reason: 'la carte utilise la barre flottante, une seule instance visible',
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
