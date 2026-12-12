import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/geolocation.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/features/record/record_controller.dart';
import 'package:shrooom/features/record/record_flow_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';

class FakeGeolocation implements Geolocation {
  const FakeGeolocation();

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<LocationPermission> requestPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position?> getLastKnownPosition() async => null;

  @override
  Stream<Position> positionStream() => const Stream.empty();

  @override
  Future<Position> getCurrentPosition({
    required LocationSettings locationSettings,
  }) async {
    return Position(
      latitude: 48.405,
      longitude: 2.701,
      timestamp: DateTime(2025, 10, 14),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

class _Launcher extends StatelessWidget {
  const _Launcher();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const RecordFlowScreen()),
          ),
          child: const Text('open'),
        ),
      ),
    );
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Directory tempDir;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tempDir = Directory.systemTemp.createTempSync('shrooom_record_test');
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        photoStoreDirProvider.overrideWithValue(tempDir),
        geolocatorProvider.overrideWithValue(const FakeGeolocation()),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    tempDir.deleteSync(recursive: true);
  });

  Future<void> pumpFlow(
    WidgetTester tester, {
    Size surface = const Size(390, 1400),
  }) async {
    await tester.binding.setSurfaceSize(surface);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const _Launcher(),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  FilledButton footerButton(WidgetTester tester, String label) {
    return tester.widget<FilledButton>(
      find.ancestor(of: find.text(label), matching: find.byType(FilledButton)),
    );
  }

  Future<void> goToLocationStepWithNewSpecies(
    WidgetTester tester,
    AppLocalizations l10n,
  ) async {
    expect(find.text(l10n.recordStep1Title), findsOneWidget);

    await tester.tap(find.text(l10n.actionContinue));
    await tester.pumpAndSettle();
    expect(find.text(l10n.recordStep2Title), findsOneWidget);
    expect(footerButton(tester, l10n.actionContinue).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'cèpe');
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.recordCreateSpecies('cèpe')));
    await tester.pumpAndSettle();
    expect(footerButton(tester, l10n.actionContinue).onPressed, isNotNull);
    expect(find.text(l10n.recordCreateSpecies('cèpe')), findsNothing);

    await tester.tap(find.text(l10n.actionContinue));
    await tester.pumpAndSettle();
    expect(find.text(l10n.recordStep3Title), findsOneWidget);
  }

  testWidgets('records a find without location through the 3 steps', (
    tester,
  ) async {
    await pumpFlow(tester);
    final l10n = lookupAppLocalizations(const Locale('en'));

    await goToLocationStepWithNewSpecies(tester, l10n);

    await tester.tap(find.text(l10n.recordSkipLocation));
    await tester.pumpAndSettle();

    expect(find.byType(RecordFlowScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);

    final finds = await tester.runAsync(
      () => container.read(findRepositoryProvider).watchAll().first,
    );
    expect(finds, hasLength(1));
    expect(finds!.single.species.name, 'cèpe');
    expect(finds.single.find.spotId, isNull);
  });

  testWidgets('saves the prefilled pin as the find location', (tester) async {
    await pumpFlow(tester);
    final l10n = lookupAppLocalizations(const Locale('en'));

    await goToLocationStepWithNewSpecies(tester, l10n);
    expect(find.text('48.405° N · 2.701° E'), findsOneWidget);

    await tester.tap(find.text(l10n.recordSave));
    await tester.pumpAndSettle();

    expect(find.byType(RecordFlowScreen), findsNothing);
    final finds = await tester.runAsync(
      () => container.read(findRepositoryProvider).watchAll().first,
    );
    expect(finds, hasLength(1));
    expect(finds!.single.species.name, 'cèpe');
    expect(finds.single.find.spotId, isNotNull);
    expect(finds.single.find.latitude, closeTo(48.405, 0.0001));
    expect(finds.single.find.longitude, closeTo(2.701, 0.0001));
  });

  testWidgets('the found date can be changed in step 2', (tester) async {
    await pumpFlow(tester, surface: const Size(800, 600));
    final l10n = lookupAppLocalizations(const Locale('en'));

    expect(find.text(l10n.recordStep1Title), findsOneWidget);
    await tester.tap(find.text(l10n.actionContinue));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'cèpe');
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.recordCreateSpecies('cèpe')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(l10n.harvestDateLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.harvestDateLabel));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final day = now.day > 15 ? 5 : 1;
    final dayCell = find.descendant(
      of: find.byType(Dialog),
      matching: find.text('$day'),
    );
    await tester.tap(dayCell.first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.actionContinue));
    await tester.pumpAndSettle();
    expect(find.text(l10n.recordStep3Title), findsOneWidget);
    await tester.tap(find.text(l10n.recordSave));
    await tester.pumpAndSettle();

    final finds = await tester.runAsync(
      () => container.read(findRepositoryProvider).watchAll().first,
    );
    expect(finds, hasLength(1));
    expect(finds!.single.find.foundAt.day, day);
    expect(finds.single.find.foundAt.month, now.month);
  });

  test(
    'discarding the draft removes a species created from the query',
    () async {
      final repo = container.read(speciesRepositoryProvider);
      await repo.getOrCreateByName('Girolle');
      final controller = container.read(recordControllerProvider.notifier);
      container.read(recordControllerProvider);
      controller.setSpeciesQuery('cèpe de borde');
      await controller.createSpeciesFromQuery();
      await controller.discard();
      final names = (await repo.watchAll().first).map((e) => e.name);
      expect(names, [
        'Girolle',
      ], reason: 'l\'espèce créée puis annulée disparaît');
    },
  );

  test('editing the species query clears a previous selection', () {
    final controller = container.read(recordControllerProvider.notifier);
    controller.selectSpecies(id: 's1', name: 'girolle');
    controller.setSpeciesQuery('cepe');
    expect(container.read(recordControllerProvider).hasSpecies, isFalse);

    controller.selectSpecies(id: 's1', name: 'girolle');
    controller.setSpeciesQuery(' girolle ');
    expect(container.read(recordControllerProvider).hasSpecies, isTrue);
  });

  testWidgets('cancel discards the draft and closes the flow', (tester) async {
    await pumpFlow(tester);
    final l10n = lookupAppLocalizations(const Locale('en'));

    await tester.tap(find.text(l10n.actionCancel));
    await tester.pumpAndSettle();

    expect(find.byType(RecordFlowScreen), findsNothing);
  });
}
