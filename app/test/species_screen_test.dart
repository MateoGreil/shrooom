import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show MapCamera, TileLayer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shrooom/app/home_shell.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/geolocation.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/data/repositories/spot_repository.dart';
import 'package:shrooom/features/map/map_filters.dart';
import 'package:shrooom/features/species/species_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

import 'support/catalog_fixtures.dart';
import 'support/widget_test_support.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  HttpOverrides.global = NoNetworkHttpOverrides();

  const north = LatLng(48.405, 2.701);
  const south = LatLng(46.5, 3.0);
  final seeAllOnMap = find.text('Voir ces récoltes sur la carte');
  Finder seeFindOnMap() =>
      find.bySemanticsLabel('Voir cette récolte sur la carte');

  late AppDatabase db;
  late Directory tmpDir;
  late FindRepository finds;
  late SpotRepository spots;

  setUp(() {
    db = openTestDatabase();
    tmpDir = Directory.systemTemp.createTempSync('shrooom-species');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    finds = FindRepository(db, PhotoStore(tmpDir), SpeciesRepository(db));
    spots = SpotRepository(db);
  });

  Future<void> seedHarvest({
    required int day,
    LatLng? position,
    String? spotId,
  }) async {
    await SpeciesRepository(db).rememberCatalogSpecies(fixtureGirolle);
    await finds.save(
      FindDraft(
        speciesId: fixtureGirolle.id,
        spotId: spotId,
        latitude: position?.latitude,
        longitude: position?.longitude,
        foundAt: DateTime(2024, 10, day),
      ),
    );
  }

  Future<void> pumpSpecies(
    WidgetTester tester, {
    bool showSheetLink = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
          catalogIndexProvider.overrideWith((ref) async => fixtureCatalog),
          currentLocationProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => SpeciesScreen(
              speciesId: fixtureGirolle.id,
              speciesName: fixtureGirolle.displayName,
              showSheetLink: showSheetLink,
            ),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('Mes récoltes'), findsOneWidget);
  }

  MapCamera openedMap(WidgetTester tester) {
    expect(find.byType(SpeciesScreen), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeShell)),
    );
    expect(container.read(tabIndexProvider), 2);
    expect(container.read(mapFiltersProvider).speciesId, fixtureGirolle.id);
    return MapCamera.of(tester.element(find.byType(TileLayer)));
  }

  testWidgets('the pin of a harvest centres the map on that harvest', (
    tester,
  ) async {
    await seedHarvest(day: 14, position: north);
    await seedHarvest(day: 5, position: south);
    await pumpSpecies(tester);

    await tester.tap(seeFindOnMap().last);
    await tester.pumpAndSettle();

    final camera = openedMap(tester);
    expect(camera.center.latitude, closeTo(south.latitude, 0.001));
    expect(camera.center.longitude, closeTo(south.longitude, 0.001));
    expect(camera.visibleBounds.contains(north), isFalse);

    await closeTestApp(tester, db);
  });

  testWidgets('the map link frames every harvest of the species', (
    tester,
  ) async {
    await seedHarvest(day: 14, position: north);
    await seedHarvest(day: 5, position: south);
    await pumpSpecies(tester);

    await tester.tap(seeAllOnMap);
    await tester.pumpAndSettle();

    final camera = openedMap(tester);
    expect(camera.visibleBounds.contains(north), isTrue);
    expect(camera.visibleBounds.contains(south), isTrue);

    await closeTestApp(tester, db);
  });

  testWidgets('a harvest located only by its spot keeps its map links', (
    tester,
  ) async {
    await SpeciesRepository(db).rememberCatalogSpecies(fixtureGirolle);
    final spot = await spots.upsert(
      SpotCircle(GeoPoint(north.latitude, north.longitude), 80),
      speciesId: fixtureGirolle.id,
    );
    await seedHarvest(day: 14, spotId: spot.spot.id);
    await pumpSpecies(tester);

    expect(seeAllOnMap, findsOneWidget);
    expect(seeFindOnMap(), findsOneWidget);

    await tester.tap(seeFindOnMap());
    await tester.pumpAndSettle();
    expect(openedMap(tester).visibleBounds.contains(north), isTrue);

    await closeTestApp(tester, db);
  });

  testWidgets('a harvest without any location has no map link', (tester) async {
    await seedHarvest(day: 14);
    await pumpSpecies(tester);

    expect(seeAllOnMap, findsNothing);
    expect(seeFindOnMap(), findsNothing);

    await closeTestApp(tester, db);
  });

  testWidgets('the sheet link is hidden when coming from the sheet', (
    tester,
  ) async {
    await seedHarvest(day: 14, position: north);

    await pumpSpecies(tester);
    expect(find.text('Fiche de l’espèce'), findsOneWidget);

    await pumpSpecies(tester, showSheetLink: false);
    expect(find.text('Fiche de l’espèce'), findsNothing);

    await closeTestApp(tester, db);
  });
}
