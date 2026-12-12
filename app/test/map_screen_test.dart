import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart'
    show MapCamera, MarkerLayer, TileLayer;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/core/theme/app_colors.dart';
import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/geolocation.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/data/repositories/spot_repository.dart';
import 'package:shrooom/features/harvest/harvest_screen.dart';
import 'package:shrooom/features/map/map_screen.dart';
import 'package:shrooom/features/map/spot_palette.dart';
import 'package:shrooom/features/record/record_controller.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/shroom_map.dart';

class _SeededMapFilter extends MapFilter {
  _SeededMapFilter(this.initial);

  final String? initial;

  @override
  String? build() => initial;
}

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

class _FakeGeolocation implements Geolocation {
  const _FakeGeolocation();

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
  Future<Position> getCurrentPosition({
    required LocationSettings locationSettings,
  }) async => Position(
    longitude: 2.701,
    latitude: 48.405,
    timestamp: DateTime(2026, 10, 14, 9, 41),
    accuracy: 5,
    altitude: 120,
    altitudeAccuracy: 5,
    heading: 0,
    headingAccuracy: 5,
    speed: 0,
    speedAccuracy: 0,
  );
}

typedef MapTestEnv = ({AppDatabase db, String speciesId});

Future<MapTestEnv> _seededEnv() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());

  final speciesRepo = SpeciesRepository(db);
  final spotRepo = SpotRepository(db);
  final findRepo = FindRepository(
    db,
    PhotoStore(Directory.systemTemp.createTempSync('shrooom-map-test-photos')),
    speciesRepo,
  );

  final species = await speciesRepo.getOrCreateByName('Girolle');
  final spot = await spotRepo.upsert(
    const SpotCircle(GeoPoint(48.405, 2.701), 300),
    name: 'Zone test',
  );
  await findRepo.save(
    FindDraft(
      speciesId: species.id,
      spotId: spot.spot.id,
      latitude: 48.405,
      longitude: 2.701,
      foundAt: DateTime(2026, 10, 14),
    ),
  );
  await findRepo.save(
    FindDraft(
      speciesId: species.id,
      latitude: 48.408,
      longitude: 2.706,
      foundAt: DateTime(2026, 10, 13),
    ),
  );

  return (db: db, speciesId: species.id);
}

Future<void> _disposeApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  await db.close();
}

Widget _mapApp(MapTestEnv env, {Widget? home, String? seededFilter}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(env.db),
      photoStoreDirProvider.overrideWithValue(
        Directory('shrooom-map-test-photos'),
      ),
      geolocatorProvider.overrideWithValue(const _FakeGeolocation()),
      currentLocationProvider.overrideWith(
        (ref) async => const LatLng(48.405, 2.701),
      ),
      if (seededFilter != null)
        mapFilterProvider.overrideWith(() => _SeededMapFilter(seededFilter)),
    ],
    child: MaterialApp(
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      home: home ?? const MapScreen(),
    ),
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  HttpOverrides.global = _NoNetworkHttpOverrides();

  test('SpotPalette : couleur stable par espèce, inconnue en muted', () {
    const amanite = SpeciesEntry(id: 'a', name: 'Amanite', nameKey: 'amanite');
    const cepe = SpeciesEntry(
      id: 'c',
      name: 'Cèpe de Bordeaux',
      nameKey: 'cèpe de bordeaux',
    );
    const girolle = SpeciesEntry(id: 'g', name: 'Girolle', nameKey: 'girolle');
    const ordered = [amanite, cepe, girolle];

    expect(SpotPalette.colorFor(amanite.id, ordered), AppColors.forest);
    expect(SpotPalette.colorFor(cepe.id, ordered), AppColors.ocre);
    expect(SpotPalette.colorFor(girolle.id, ordered), AppColors.terra);
    expect(SpotPalette.colorFor('unknown', ordered), AppColors.muted);

    final longOrder = List.generate(
      12,
      (i) => SpeciesEntry(id: 's$i', name: 'Espèce $i', nameKey: 'espèce $i'),
    );
    expect(SpotPalette.colorFor('s0', longOrder), AppColors.forest);
    expect(
      SpotPalette.colorFor('s10', longOrder),
      AppColors.forest,
      reason: 'la palette boucle via modulo',
    );
  });

  test('labels pluriels courts : +s, terminaisons eau/ou/s/x inchangées', () {
    expect(
      const SpeciesEntry(id: 'g', name: 'Girolle', nameKey: 'girolle').label,
      'Girolles',
    );
    expect(
      const SpeciesEntry(
        id: 'c',
        name: 'Cèpe de Bordeaux',
        nameKey: 'cèpe de bordeaux',
      ).label,
      'Cèpe de Bordeaux',
      reason: 'terminaison en « x » → inchangé',
    );
    expect(
      const SpeciesEntry(
        id: 'm',
        name: 'Amanite tue-mouches',
        nameKey: 'amanite tue-mouches',
      ).label,
      'Amanite tue-mouches',
      reason: 'terminaison en « s » → inchangé',
    );
    expect(
      const SpeciesEntry(id: 'p', name: 'Pied de mouton', nameKey: 'p').label,
      'Pied de moutons',
    );
    expect(
      const SpeciesEntry(id: 'j', name: 'Pleurote', nameKey: 'j').label,
      'Pleurotes',
    );
  });

  testWidgets('carte globale : overlays, label de zone, pin isolé', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();
    final env = await _seededEnv();

    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    expect(find.text('Search a place, a species…'), findsOneWidget);
    expect(find.bySemanticsLabel('Filter spots'), findsOneWidget);

    expect(find.bySemanticsLabel('Recenter on my position'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove filter'), findsNothing);

    expect(
      find.text('Girolles'),
      findsOneWidget,
      reason: 'le spot porte le label pluriel de son espèce dominante',
    );
    expect(
      find.byType(ShroomPin),
      findsOneWidget,
      reason: 'la trouvaille sans spot devient un pin terra',
    );
    expect(
      find.text('© OpenStreetMap contributors'),
      findsOneWidget,
      reason: 'la politique des tuiles OSM impose une attribution visible',
    );

    await _disposeApp(tester, env.db);
    semanticsHandle.dispose();
  });

  testWidgets(
    'variante filtrée : puce espèce, retrait → filtre vidé (plus de pop)',
    (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      final env = await _seededEnv();

      await tester.pumpWidget(_mapApp(env, seededFilter: env.speciesId));
      await tester.pumpAndSettle();

      expect(
        find.text('Girolle'),
        findsOneWidget,
        reason: 'la puce filtre porte le nom de l’espèce filtrée',
      );
      expect(find.bySemanticsLabel('Remove filter'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Remove filter'));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Remove filter'),
        findsNothing,
        reason:
            'retirer le filtre vide le filtre et revient à la carte globale',
      );
      expect(find.text('Girolle'), findsNothing);

      await _disposeApp(tester, env.db);
      semanticsHandle.dispose();
    },
  );

  testWidgets(
    'filtre espèce : un spot contenant l\'espèce reste visible même si elle est minoritaire',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final speciesRepo = SpeciesRepository(db);
      final spotRepo = SpotRepository(db);
      final findRepo = FindRepository(
        db,
        PhotoStore(Directory.systemTemp.createTempSync('shrooom-map-minority')),
        speciesRepo,
      );
      final cepe = await speciesRepo.getOrCreateByName('Cèpe');
      final girolle = await speciesRepo.getOrCreateByName('Girolle');
      final spot = await spotRepo.upsert(
        const SpotCircle(GeoPoint(48.405, 2.701), 300),
        name: 'Zone mixte',
      );
      for (var i = 0; i < 2; i++) {
        await findRepo.save(
          FindDraft(
            speciesId: cepe.id,
            spotId: spot.spot.id,
            latitude: 48.405,
            longitude: 2.701,
            foundAt: DateTime(2026, 10, 14),
          ),
        );
      }
      await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          spotId: spot.spot.id,
          latitude: 48.405,
          longitude: 2.701,
          foundAt: DateTime(2026, 10, 13),
        ),
      );
      final env = (db: db, speciesId: girolle.id);

      await tester.pumpWidget(_mapApp(env, seededFilter: env.speciesId));
      await tester.pumpAndSettle();

      expect(
        find.text('Cèpes'),
        findsOneWidget,
        reason: 'le spot contient la girolle filtrée : il doit rester affiché (label = espèce dominante)',
      );

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets(
    'libellé de spot : centré sur toutes les formes, pas sur la première',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final speciesRepo = SpeciesRepository(db);
      final spotRepo = SpotRepository(db);
      final findRepo = FindRepository(
        db,
        PhotoStore(Directory.systemTemp.createTempSync('shrooom-map-label')),
        speciesRepo,
      );
      final girolle = await speciesRepo.getOrCreateByName('Girolle');
      const center = GeoPoint(48.4, 2.7);
      final circle = await spotRepo.upsert(SpotCircle(center, 80));
      await spotRepo.upsert(
        SpotArea(const [
          GeoPoint(48.4005, 2.701),
          GeoPoint(48.4005, 2.703),
          GeoPoint(48.3995, 2.703),
          GeoPoint(48.3995, 2.701),
        ]),
      );
      expect(
        (await spotRepo.watchAll().first).single.spot.id,
        circle.spot.id,
        reason: 'les deux parties se chevauchent : un seul spot',
      );
      await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          spotId: circle.spot.id,
          latitude: 48.4,
          longitude: 2.7,
          foundAt: DateTime(2026, 10, 14),
        ),
      );
      final env = (db: db, speciesId: girolle.id);

      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      final layers = tester.widgetList<MarkerLayer>(find.byType(MarkerLayer));
      final labelMarkers = [
        for (final layer in layers)
          for (final marker in layer.markers)
            if (marker.width == 240) marker,
      ];
      expect(labelMarkers, hasLength(1));
      final point = labelMarkers.single.point;
      expect(point.latitude, greaterThan(48.3995));
      expect(point.longitude, closeTo(2.7010, 0.0001));
      expect(
        point.longitude - 2.7,
        greaterThan(0.0005),
        reason: 'le libellé est décalé vers la zone, pas au centre du cercle',
      );

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets('tap sur une zone → fiche récolte, suppression depuis la carte', (
    tester,
  ) async {
    final env = await _seededEnv();
    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Girolles'));
    await tester.pumpAndSettle();

    expect(find.byType(HarvestScreen), findsOneWidget);
    expect(
      find.text('Girolle'),
      findsOneWidget,
      reason: 'la récolte rattachée au spot est ouverte',
    );

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete harvest'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete harvest').last);
    await tester.pumpAndSettle();

    expect(find.byType(HarvestScreen), findsNothing);
    expect(
      find.text('Girolles'),
      findsNothing,
      reason: 'le spot orphelin a disparu de la carte',
    );

    await _disposeApp(tester, env.db);
  });

  testWidgets('tap sur une zone de spot ouvre sa page récolte', (tester) async {
    final env = await _seededEnv();
    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    final camera = MapCamera.of(tester.element(find.byType(TileLayer)));
    final insideZone = camera.latLngToScreenOffset(
      const LatLng(48.4068, 2.701),
    );
    await tester.tapAt(insideZone);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byType(HarvestScreen), findsOneWidget);

    await _disposeApp(tester, env.db);
  });

  testWidgets('sheet de filtre : sélection et retrait du filtre local', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();
    final env = await _seededEnv();

    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Filter spots'));
    await tester.pumpAndSettle();
    expect(find.text('Filter by species'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Girolle'), findsOneWidget);

    await tester.tap(find.text('Girolle'));
    await tester.pumpAndSettle();
    expect(
      find.text('Girolle'),
      findsOneWidget,
      reason: 'la puce filtre locale remplace le sheet',
    );
    expect(find.bySemanticsLabel('Remove filter'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Remove filter'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Remove filter'), findsNothing);

    await _disposeApp(tester, env.db);
    semanticsHandle.dispose();
  });
}
