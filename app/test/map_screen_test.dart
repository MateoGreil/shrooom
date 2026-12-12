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
import 'package:shrooom/features/map/spot_screen.dart';
import 'package:shrooom/shared/widgets/find_card.dart';
import 'package:shrooom/features/map/spot_palette.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/shroom_map.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

class _MapTab extends TabIndex {
  @override
  int build() => 2;
}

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
  Stream<Position> positionStream() => const Stream.empty();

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

typedef MapTestEnv = ({AppDatabase db, String speciesId, Directory photosDir});

Future<MapTestEnv> _seededEnv() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());

  final speciesRepo = SpeciesRepository(db);
  final spotRepo = SpotRepository(db);
  final photosDir = Directory.systemTemp.createTempSync(
    'shrooom-map-test-photos',
  );
  addTearDown(() => photosDir.deleteSync(recursive: true));
  final findRepo = FindRepository(db, PhotoStore(photosDir), speciesRepo);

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

  return (db: db, speciesId: species.id, photosDir: photosDir);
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
      photoStoreDirProvider.overrideWithValue(env.photosDir),
      geolocatorProvider.overrideWithValue(const _FakeGeolocation()),
      currentLocationProvider.overrideWith(
        (ref) => Stream.value(const LatLng(48.405, 2.701)),
      ),
      tabIndexProvider.overrideWith(_MapTab.new),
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

  testWidgets('carte globale : overlays, label de zone, pin isolé', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();
    final env = await _seededEnv();

    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    expect(find.text('Search a species…'), findsOneWidget);
    expect(find.bySemanticsLabel('Filter spots'), findsOneWidget);

    expect(find.bySemanticsLabel('Remove filter'), findsNothing);

    expect(
      find.text('Zone test'),
      findsOneWidget,
      reason: 'le nom du spot prime sur l\'espèce',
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
      final minorityPhotos = Directory.systemTemp.createTempSync(
        'shrooom-map-minority',
      );
      addTearDown(() => minorityPhotos.deleteSync(recursive: true));
      final findRepo = FindRepository(
        db,
        PhotoStore(minorityPhotos),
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
      final env = (db: db, speciesId: girolle.id, photosDir: minorityPhotos);

      await tester.pumpWidget(_mapApp(env, seededFilter: env.speciesId));
      await tester.pumpAndSettle();

      expect(
        find.text('Zone mixte'),
        findsOneWidget,
        reason: 'le spot contient la girolle filtrée : il reste affiché, avec son nom',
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
      final labelPhotos = Directory.systemTemp.createTempSync(
        'shrooom-map-label',
      );
      addTearDown(() => labelPhotos.deleteSync(recursive: true));
      final findRepo = FindRepository(db, PhotoStore(labelPhotos), speciesRepo);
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
      final env = (db: db, speciesId: girolle.id, photosDir: labelPhotos);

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

  testWidgets(
    'page spot : récoltes, spot voisin, suppression détache les récoltes',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final speciesRepo = SpeciesRepository(db);
      final spotRepo = SpotRepository(db);
      final spotPagePhotos = Directory.systemTemp.createTempSync(
        'shrooom-spot-page',
      );
      addTearDown(() => spotPagePhotos.deleteSync(recursive: true));
      final findRepo = FindRepository(
        db,
        PhotoStore(spotPagePhotos),
        speciesRepo,
      );
      final girolle = await speciesRepo.getOrCreateByName('Girolle');
      final chanterelle = await speciesRepo.getOrCreateByName('Chanterelle');
      final spotA = await spotRepo.upsert(
        const SpotCircle(GeoPoint(48.4, 2.7), 80),
      );
      final spotB = await spotRepo.upsert(
        const SpotCircle(GeoPoint(48.405, 2.705), 80),
      );
      await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          spotId: spotA.spot.id,
          latitude: 48.4,
          longitude: 2.7,
          foundAt: DateTime(2026, 10, 14, 9),
        ),
      );
      await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          spotId: spotA.spot.id,
          latitude: 48.4,
          longitude: 2.7,
          quantity: 3,
          foundAt: DateTime(2026, 10, 13, 9),
        ),
      );
      await findRepo.save(
        FindDraft(
          speciesId: chanterelle.id,
          spotId: spotB.spot.id,
          latitude: 48.405,
          longitude: 2.705,
          foundAt: DateTime(2026, 10, 12, 9),
        ),
      );
      final env = (db: db, speciesId: girolle.id, photosDir: spotPagePhotos);

      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Girolle'));
      await tester.pumpAndSettle();

      expect(find.byType(SpotScreen), findsOneWidget);
      expect(find.text('Harvests'), findsOneWidget);
      expect(
        find.widgetWithText(FindCard, 'Girolle'),
        findsNWidgets(2),
        reason: 'les récoltes du spot sont listées',
      );
      expect(find.text('Nearby spots'), findsOneWidget);
      expect(
        find.widgetWithText(FindCard, 'Chanterelle'),
        findsOneWidget,
        reason: 'le spot voisin apparaît avec son espèce dominante',
      );
      expect(find.textContaining(RegExp(r'^\d{3} m$')), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete spot'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete spot').last);
      await tester.pumpAndSettle();

      expect(find.byType(SpotScreen), findsNothing);
      expect(
        find.text('Zone test'),
        findsNothing,
        reason: 'le spot supprimé n\'est plus sur la carte',
      );
      expect(
        find.byType(ShroomPin),
        findsNWidgets(2),
        reason: 'les récoltes détachées deviennent des pins isolés',
      );
      expect(find.text('Chanterelle'), findsOneWidget);

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets(
    'page spot : supprimer la dernière récolte referme la page (spot orphelin)',
    (tester) async {
      final env = await _seededEnv();
      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Zone test'));
      await tester.pumpAndSettle();
      expect(find.byType(SpotScreen), findsOneWidget);

      await tester.tap(find.widgetWithText(FindCard, 'Girolle'));
      await tester.pumpAndSettle();
      expect(find.byType(HarvestScreen), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete harvest'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete harvest').last);
      await tester.pumpAndSettle();

      expect(
        find.byType(HarvestScreen),
        findsNothing,
        reason: 'la fiche récolte est fermée après la suppression',
      );
      expect(
        find.byType(SpotScreen),
        findsNothing,
        reason: 'le spot orphelin disparaît et sa page se referme',
      );
      expect(
        find.text('Zone test'),
        findsNothing,
        reason: 'plus de libellé sur la carte',
      );
      expect(
        find.byType(ShroomPin),
        findsOneWidget,
        reason:
            'il ne reste que le pin isolé existant : la récolte est supprimée',
      );

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets(
    'un spot réduit à un point affiche un pin et son libellé au-dessus',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final speciesRepo = SpeciesRepository(db);
      final spotRepo = SpotRepository(db);
      final pointSpotPhotos = Directory.systemTemp.createTempSync(
        'shrooom-point-spot',
      );
      addTearDown(() => pointSpotPhotos.deleteSync(recursive: true));
      final findRepo = FindRepository(
        db,
        PhotoStore(pointSpotPhotos),
        speciesRepo,
      );
      final pleurote = await speciesRepo.getOrCreateByName('Pleurote');
      final spot = await spotRepo.upsert(
        const SpotPoint(GeoPoint(48.405, 2.701)),
      );
      await findRepo.save(
        FindDraft(
          speciesId: pleurote.id,
          spotId: spot.spot.id,
          latitude: 48.405,
          longitude: 2.701,
          foundAt: DateTime(2026, 10, 14),
        ),
      );
      final env = (db: db, speciesId: pleurote.id, photosDir: pointSpotPhotos);

      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      expect(find.byType(ShroomPin), findsOneWidget);
      final label = find.text('Pleurote');
      expect(label, findsOneWidget);

      final pinRect = tester.getRect(find.byType(ShroomPin));
      final labelRect = tester.getRect(label);
      expect(
        labelRect.bottom,
        lessThanOrEqualTo(pinRect.top),
        reason: 'le libellé est au-dessus du pin',
      );
      final camera2 = MapCamera.of(tester.element(find.byType(TileLayer)));
      final anchorY = camera2
          .latLngToScreenOffset(const LatLng(48.405, 2.701))
          .dy;
      expect(
        pinRect.bottom,
        closeTo(anchorY, 2),
        reason: 'la pointe du pin marque la position exacte',
      );

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets('tap sur un pin isolé ouvre sa page récolte', (tester) async {
    final env = await _seededEnv();
    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    final pin = find.byType(ShroomPin).first;
    await tester.tapAt(tester.getCenter(pin));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byType(HarvestScreen), findsOneWidget);
    expect(find.textContaining('13 October'), findsOneWidget);

    await _disposeApp(tester, env.db);
  });

  testWidgets('la recherche de la carte filtre sur une espèce locale', (
    tester,
  ) async {
    final env = await _seededEnv();
    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'giro');
    await tester.pumpAndSettle();
    expect(find.text('Girolle'), findsWidgets);

    await tester.tap(find.text('Girolle').last);
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Remove filter'), findsOneWidget);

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
