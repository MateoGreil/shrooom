import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/geolocation.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/features/catalogue/catalogue_screen.dart';
import 'package:shrooom/features/record/record_flow_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';

import 'support/catalog_fixtures.dart';
import 'support/widget_test_support.dart';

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
          child: Text(AppLocalizations.of(context).homeRecord),
        ),
      ),
    );
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  HttpOverrides.global = NoNetworkHttpOverrides();

  late AppDatabase db;
  late Directory tempDir;
  final l10n = lookupAppLocalizations(const Locale('fr'));
  final browser = find.byType(CatalogueBrowser);
  final search = find.descendant(of: browser, matching: find.byType(TextField));
  final chooseSpecies = find.widgetWithText(
    OutlinedButton,
    'Choisir une espèce',
  );
  final continueButton = find.widgetWithText(FilledButton, l10n.actionContinue);

  setUp(() {
    db = openTestDatabase();
    tempDir = Directory.systemTemp.createTempSync('shrooom_record_test');
    addTearDown(() => tempDir.deleteSync(recursive: true));
  });

  Future<void> pumpFlow(
    WidgetTester tester, {
    Size surface = const Size(390, 1400),
  }) async {
    await tester.binding.setSurfaceSize(surface);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tempDir),
          geolocatorProvider.overrideWithValue(const FakeGeolocation()),
          catalogIndexProvider.overrideWith((ref) async => fixtureCatalog),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const _Launcher(),
        ),
      ),
    );
    await tester.tap(find.text(l10n.homeRecord));
    await tester.pumpAndSettle();
  }

  Future<void> goToSpeciesStep(WidgetTester tester) async {
    expect(find.text(l10n.recordStep1Title), findsOneWidget);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text(l10n.recordStep2Title), findsOneWidget);
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
  }

  Future<void> selectCepe(WidgetTester tester) async {
    await tester.tap(chooseSpecies);
    await tester.pumpAndSettle();
    expect(find.text('Rechercher un nom…'), findsOneWidget);
    await tester.enterText(search, 'cepe');
    await tester.pumpAndSettle();

    await tester.tap(find.text(fixtureCepe.displayName));
    await tester.pumpAndSettle();
    expect(browser, findsNothing);
    expect(
      find.widgetWithText(OutlinedButton, fixtureCepe.displayName),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);
  }

  Future<void> goToLocationStep(WidgetTester tester) async {
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text(l10n.recordStep3Title), findsOneWidget);
  }

  Future<FindEntry> savedFind(WidgetTester tester) async {
    final rows = await tester.runAsync(() => db.select(db.findsTable).get());
    return rows!.single;
  }

  Future<void> expectEmptyDatabase(WidgetTester tester) async {
    final species = await tester.runAsync(
      () => db.select(db.speciesTable).get(),
    );
    final finds = await tester.runAsync(() => db.select(db.findsTable).get());
    expect(species, isEmpty);
    expect(finds, isEmpty);
  }

  testWidgets('records a catalogue species without location', (tester) async {
    await pumpFlow(tester);
    await goToSpeciesStep(tester);
    await selectCepe(tester);
    await goToLocationStep(tester);
    await expectEmptyDatabase(tester);

    await tester.tap(find.text(l10n.recordSkipLocation));
    await tester.pumpAndSettle();

    expect(find.byType(RecordFlowScreen), findsNothing);
    final saved = await savedFind(tester);
    expect(saved.speciesId, fixtureCepe.id);
    expect(saved.spotId, isNull);
    final species = await tester.runAsync(
      () => db.select(db.speciesTable).get(),
    );
    expect(species!.single.name, fixtureCepe.displayName);

    await closeTestApp(tester, db);
  });

  testWidgets('saves the prefilled pin as the find location', (tester) async {
    await pumpFlow(tester);
    await goToSpeciesStep(tester);
    await selectCepe(tester);
    await goToLocationStep(tester);
    expect(find.text('48,405° N · 2,701° E'), findsOneWidget);

    await tester.tap(find.text(l10n.recordSave));
    await tester.pumpAndSettle();

    expect(find.byType(RecordFlowScreen), findsNothing);
    final saved = await savedFind(tester);
    expect(saved.speciesId, fixtureCepe.id);
    expect(saved.spotId, isNotNull);
    expect(saved.latitude, closeTo(48.405, 0.0001));
    expect(saved.longitude, closeTo(2.701, 0.0001));

    await closeTestApp(tester, db);
  });

  testWidgets('the found date can be changed in step 2', (tester) async {
    await pumpFlow(tester, surface: const Size(800, 600));
    await goToSpeciesStep(tester);
    await selectCepe(tester);

    final label = find.text(l10n.harvestDateLabel);
    final material = MaterialLocalizations.of(tester.element(label));
    await tester.ensureVisible(label);
    await tester.pumpAndSettle();
    await tester.tap(label);
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final selected = DateTime(now.year, now.month - 1, 5);
    await tester.tap(find.byTooltip(material.previousMonthTooltip));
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

    await goToLocationStep(tester);
    await tester.tap(find.text(l10n.recordSave));
    await tester.pumpAndSettle();

    final saved = await savedFind(tester);
    expect(DateUtils.dateOnly(saved.foundAt), selected);

    await closeTestApp(tester, db);
  });

  testWidgets('an unknown name cannot be selected or recorded', (tester) async {
    await pumpFlow(tester);
    await goToSpeciesStep(tester);
    await tester.tap(chooseSpecies);
    await tester.pumpAndSettle();

    await tester.enterText(search, 'Espèce qui ne figure pas au catalogue');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(browser, findsOneWidget);
    expect(find.text(l10n.catalogueEmpty), findsOneWidget);
    expect(find.text(fixtureCepe.displayName), findsNothing);

    await tester.tap(find.text('Choisir une espèce'));
    await tester.pumpAndSettle();
    expect(browser, findsNothing);
    expect(chooseSpecies, findsOneWidget);
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
    await expectEmptyDatabase(tester);

    await closeTestApp(tester, db);
  });

  testWidgets('cancelling an empty draft closes the flow immediately', (
    tester,
  ) async {
    await pumpFlow(tester);
    await tester.tap(find.text(l10n.actionCancel));
    await tester.pumpAndSettle();

    expect(find.byType(RecordFlowScreen), findsNothing);
    expect(find.text(l10n.homeRecord), findsOneWidget);

    await closeTestApp(tester, db);
  });

  testWidgets('cancelling after selection does not persist the draft', (
    tester,
  ) async {
    await pumpFlow(tester);
    await goToSpeciesStep(tester);
    await selectCepe(tester);
    await expectEmptyDatabase(tester);

    await tester.tap(find.text(l10n.actionBack));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.actionCancel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.recordDiscardAction));
    await tester.pumpAndSettle();

    expect(find.byType(RecordFlowScreen), findsNothing);
    await expectEmptyDatabase(tester);

    await closeTestApp(tester, db);
  });
}
