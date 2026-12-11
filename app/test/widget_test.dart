import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/main.dart';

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

  testWidgets('Shrooom builds with its theme', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(
            Directory('shrooom-widget-test-photos'),
          ),
        ],
        child: const ShrooomApp(),
      ),
    );
    expect(find.text('Home'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
