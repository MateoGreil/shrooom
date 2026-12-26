import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/catalog/catalog_model.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/geolocation.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/features/catalogue/catalogue_screen.dart';
import 'package:shrooom/features/record/record_controller.dart';
import 'package:shrooom/features/record/record_flow_screen.dart';
import 'package:shrooom/features/species/species_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/photo_tile.dart';
import 'package:shrooom/shared/widgets/shroom_back_button.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

import 'support/catalog_fixtures.dart';
import 'support/fake_image_picker.dart';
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
  late FakeImagePicker picker;
  final l10n = lookupAppLocalizations(const Locale('fr'));
  final browser = find.byType(CatalogueBrowser);
  final search = find.descendant(of: browser, matching: find.byType(TextField));
  final chooseSpecies = find.widgetWithText(
    OutlinedButton,
    'Choisir une espèce',
  );
  final continueButton = find.widgetWithText(FilledButton, l10n.actionContinue);
  final takePhotoButton = find.widgetWithText(
    FilledButton,
    l10n.recordTakePhoto,
  );
  final galleryButton = find.widgetWithText(
    OutlinedButton,
    l10n.recordPickFromGallery,
  );
  final gpsParis = File('test/fixtures/gps_paris.jpg').readAsBytesSync();
  final noGps = File('test/fixtures/no_gps.jpg').readAsBytesSync();

  setUp(() {
    db = openTestDatabase();
    tempDir = Directory.systemTemp.createTempSync('shrooom_record_test');
    addTearDown(() => tempDir.deleteSync(recursive: true));
    picker = FakeImagePicker();
    ImagePickerPlatform.instance = picker;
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
          speciesSheetProvider(fixtureCepe.id)
              .overrideWith((ref) async => _cepeSheet()),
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

  Future<void> addPhotosFromPicker(
    WidgetTester tester,
    Finder button, {
    required int expectedPhotos,
  }) async {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(RecordFlowScreen)),
    );
    await tester.runAsync(() async {
      await tester.tap(button);
      for (var i = 0; i < 500; i++) {
        if (container.read(recordControllerProvider).photos.length >=
            expectedPhotos) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      fail('the picked photos were not added within 10s');
    });
    await tester.pumpAndSettle();
  }

  RecordDraft currentDraft(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(RecordFlowScreen)))
          .read(recordControllerProvider);

  testWidgets('picking from the gallery adds every selected photo at once', (
    tester,
  ) async {
    picker.gallery.addAll([
      XFile.fromData(gpsParis, name: 'gps_paris.jpg'),
      XFile.fromData(noGps, name: 'no_gps_1.jpg'),
      XFile.fromData(noGps, name: 'no_gps_2.jpg'),
    ]);
    await pumpFlow(tester);

    await addPhotosFromPicker(tester, galleryButton, expectedPhotos: 3);

    expect(picker.requestedLimit, 6);
    expect(find.byType(PhotoTile), findsNWidgets(3));
    expect(find.byType(PhotoAddTile), findsOneWidget);
    expect(tester.widget<FilledButton>(takePhotoButton).onPressed, isNotNull);
    final draft = currentDraft(tester);
    expect(draft.foundAt, DateTime(2026, 10, 14, 9, 41));
    expect(draft.pin!.latitude, closeTo(48.856575, 0.0001));
    expect(draft.pin!.longitude, closeTo(2.352219, 0.0001));

    await goToSpeciesStep(tester);
    await selectCepe(tester);
    await goToLocationStep(tester);
    expect(find.text('48,857° N · 2,352° E'), findsOneWidget);

    await closeTestApp(tester, db);
  });

  testWidgets('photo points can be removed and recalculate circle and area', (
    tester,
  ) async {
    await pumpFlow(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(RecordFlowScreen)),
    );
    await tester.runAsync(() async {
      final controller = container.read(recordControllerProvider.notifier);
      await controller.addPhoto(gpsParis, latitude: 48.0, longitude: 2.0);
      await controller.addPhoto(gpsParis, latitude: 48.0, longitude: 2.01);
      await controller.addPhoto(gpsParis, latitude: 48.01, longitude: 2.01);
      await controller.addPhoto(gpsParis, latitude: 48.01, longitude: 2.0);
    });
    await tester.pumpAndSettle();
    await goToSpeciesStep(tester);
    await selectCepe(tester);
    await goToLocationStep(tester);

    expect(currentDraft(tester).locationPoints, hasLength(4));
    expect(
      find.byKey(const ValueKey('record-location-point-0')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('record-location-point-1')));
    await tester.pumpAndSettle();
    expect(currentDraft(tester).locationPoints, hasLength(3));
    expect(currentDraft(tester).photos, hasLength(4));

    await tester.tap(find.text('Cercle'));
    await tester.pumpAndSettle();
    expect(currentDraft(tester).locationGeometry, isA<SpotCircle>());

    await tester.tap(find.text('Zone'));
    await tester.pumpAndSettle();
    expect(currentDraft(tester).locationGeometry, isA<SpotArea>());
    expect(
      (currentDraft(tester).locationGeometry! as SpotArea).points,
      hasLength(3),
    );

    await closeTestApp(tester, db);
  });

  testWidgets('the gallery is limited to the remaining photo slots', (
    tester,
  ) async {
    XFile galleryPhoto(int i) => XFile.fromData(noGps, name: 'photo_$i.jpg');
    picker.gallery.addAll([galleryPhoto(0), galleryPhoto(1)]);
    await pumpFlow(tester);

    await addPhotosFromPicker(tester, galleryButton, expectedPhotos: 2);
    expect(picker.requestedLimit, 6);
    expect(find.byType(PhotoTile), findsNWidgets(2));

    picker.gallery.addAll([for (var i = 2; i < 6; i++) galleryPhoto(i)]);
    await addPhotosFromPicker(tester, galleryButton, expectedPhotos: 6);

    expect(picker.requestedLimit, 4);
    expect(find.byType(PhotoTile), findsNWidgets(6));
    expect(find.byType(PhotoAddTile), findsNothing);
    expect(tester.widget<FilledButton>(takePhotoButton).onPressed, isNull);
    expect(tester.widget<OutlinedButton>(galleryButton).onPressed, isNull);

    await closeTestApp(tester, db);
  });

  testWidgets('taking a photo adds it alone', (tester) async {
    picker.camera = XFile.fromData(gpsParis, name: 'camera.jpg');
    await pumpFlow(tester);

    await addPhotosFromPicker(tester, takePhotoButton, expectedPhotos: 1);

    expect(picker.requestedLimit, isNull);
    expect(find.byType(PhotoTile), findsOneWidget);
    expect(find.byType(PhotoAddTile), findsOneWidget);

    await closeTestApp(tester, db);
  });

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
    expect(find.text('Choisir une espèce'), findsOneWidget);

    await tester.tap(find.byType(ShroomBackButton));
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

  testWidgets(
    'the species page opened from the picker protects the record draft',
    (tester) async {
      final speciesRepo = SpeciesRepository(db);
      final species = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      await FindRepository(db, PhotoStore(tempDir), speciesRepo).save(
        FindDraft(
          speciesId: species.id,
          quantity: 1,
          foundAt: DateTime.now(),
          latitude: 48.85,
          longitude: 2.35,
        ),
      );
      await pumpFlow(tester, surface: const Size(800, 1400));
      await goToSpeciesStep(tester);
      await selectCepe(tester);

      await tester.tap(
        find.widgetWithText(OutlinedButton, fixtureCepe.displayName),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byTooltip(l10n.catalogueViewSheet(fixtureCepe.displayName)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.sheetMyHarvests));
      await tester.pumpAndSettle();

      expect(find.byType(SpeciesScreen), findsOneWidget);
      expect(find.byType(ShroomTabBar), findsNothing);

      await tester.tap(find.text(l10n.speciesSeeAllFinds));
      await tester.pumpAndSettle();
      expect(find.text(l10n.recordDiscardTitle), findsOneWidget);
      await tester.tap(find.text(l10n.actionCancel));
      await tester.pumpAndSettle();
      expect(find.byType(SpeciesScreen), findsOneWidget);

      await tester.tap(find.text(l10n.speciesSeeAllFinds));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.recordDiscardAction));
      await tester.pumpAndSettle();

      expect(find.byType(SpeciesScreen), findsNothing);
      expect(find.text(l10n.homeRecord), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.text(l10n.homeRecord)),
      );
      final draft = container.read(recordControllerProvider);
      expect(draft.photos, isEmpty);
      expect(draft.hasSpecies, isFalse);

      await closeTestApp(tester, db);
    },
  );
}

SpeciesSheet _cepeSheet() => SpeciesSheet(
  id: fixtureCepe.id,
  scientificName: fixtureCepe.scientificName,
  name: CatalogNames(fr: fixtureCepe.displayName),
  edibility: const SpeciesEdibility(
    value: CatalogEdibility.edible,
    conflict: false,
    flags: [],
    votes: [],
  ),
  ecology: const [],
  texts: const {'description': 'Le cèpe de Bordeaux.'},
  warnings: const [],
);
