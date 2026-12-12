import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart'
    show MapCamera, MarkerLayer, TileLayer;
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
import 'package:shrooom/features/map/spot_palette.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/buttons.dart';
import 'package:shrooom/shared/widgets/find_card.dart';
import 'package:shrooom/shared/widgets/shroom_back_button.dart';
import 'package:shrooom/shared/widgets/shroom_map.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

import 'support/catalog_fixtures.dart';
import 'support/widget_test_support.dart';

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
  final db = openTestDatabase();

  final speciesRepo = SpeciesRepository(db);
  final spotRepo = SpotRepository(db);
  final photosDir = Directory.systemTemp.createTempSync(
    'shrooom-map-test-photos',
  );
  addTearDown(() => photosDir.deleteSync(recursive: true));
  final findRepo = FindRepository(db, PhotoStore(photosDir), speciesRepo);

  final species = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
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
      locale: const Locale('fr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      home: home ?? const MapScreen(),
    ),
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  HttpOverrides.global = NoNetworkHttpOverrides();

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

    expect(find.text('Rechercher une espèce…'), findsOneWidget);
    expect(find.bySemanticsLabel('Filtrer les spots'), findsOneWidget);

    expect(find.bySemanticsLabel('Retirer le filtre'), findsNothing);

    expect(
      find.text('Zone test (Girolle)'),
      findsOneWidget,
      reason: 'un spot nommé affiche son nom suivi de l\'espèce dominante',
    );
    expect(
      find.byType(ShroomPin),
      findsOneWidget,
      reason: 'la trouvaille sans spot devient un pin terra',
    );
    expect(
      find.text('© Contributeurs OpenStreetMap'),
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
      expect(find.bySemanticsLabel('Retirer le filtre'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Retirer le filtre'));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Retirer le filtre'),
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
      final db = openTestDatabase();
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
      final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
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
        find.text('Zone mixte (Cèpe de Bordeaux)'),
        findsOneWidget,
        reason: 'le spot contient la girolle filtrée : il reste affiché, avec son nom et son espèce dominante',
      );

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets(
    'libellé de spot : centré sur toutes les formes, pas sur la première',
    (tester) async {
      final db = openTestDatabase();
      final speciesRepo = SpeciesRepository(db);
      final spotRepo = SpotRepository(db);
      final labelPhotos = Directory.systemTemp.createTempSync(
        'shrooom-map-label',
      );
      addTearDown(() => labelPhotos.deleteSync(recursive: true));
      final findRepo = FindRepository(db, PhotoStore(labelPhotos), speciesRepo);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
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
            if (marker.child is Center) marker,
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
      final db = openTestDatabase();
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
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      final chanterelle = await speciesRepo.rememberCatalogSpecies(
        fixtureChanterelle,
      );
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
      expect(find.text('Récoltes'), findsOneWidget);
      expect(
        find.widgetWithText(FindCard, 'Girolle'),
        findsNWidgets(2),
        reason: 'les récoltes du spot sont listées',
      );
      expect(find.text('Spots proches'), findsOneWidget);
      expect(
        find.widgetWithText(FindCard, 'Chanterelle'),
        findsOneWidget,
        reason: 'le spot voisin apparaît avec son espèce dominante',
      );
      expect(find.textContaining(RegExp(r'^\d{3} m$')), findsOneWidget);

      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Supprimer le spot'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(TextButton, 'Supprimer le spot').last,
      );
      await tester.pumpAndSettle();

      expect(find.byType(SpotScreen), findsNothing);
      expect(
        find.text('Zone test (Girolle)'),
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

      await tester.tap(find.text('Zone test (Girolle)'));
      await tester.pumpAndSettle();
      expect(find.byType(SpotScreen), findsOneWidget);
      expect(
        find.text('Zone test (Girolle)'),
        findsOneWidget,
        reason: 'le titre de la page reprend le libellé de la carte',
      );

      await tester.tap(find.widgetWithText(FindCard, 'Girolle'));
      await tester.pumpAndSettle();
      expect(find.byType(HarvestScreen), findsOneWidget);

      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Supprimer la récolte'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(TextButton, 'Supprimer la récolte').last,
      );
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
        find.text('Zone test (Girolle)'),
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
    'page spot : la forme du spot se remplace depuis la feuille de modification',
    (tester) async {
      final env = await _seededEnv();
      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Zone test (Girolle)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();

      expect(find.text('Forme du spot'), findsOneWidget);
      expect(find.text('Cercle'), findsOneWidget);

      await tester.tap(find.text('Cercle'));
      await tester.pumpAndSettle();

      expect(find.byType(SpotShapeScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SpotShapeScreen),
          matching: find.text('Forme du spot'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SpotShapeScreen),
          matching: find.text('Retirer le lieu'),
        ),
        findsNothing,
        reason: 'un spot ne peut pas rester sans forme',
      );

      await tester.tap(
        find.descendant(
          of: find.byType(SpotShapeScreen),
          matching: find.text('Repère'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(SpotShapeScreen),
          matching: find.text('Enregistrer'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byType(SpotShapeScreen),
        findsNothing,
        reason: 'l\'éditeur de forme se referme après l\'enregistrement',
      );
      expect(
        find.text('Modifier le spot'),
        findsNothing,
        reason: 'la feuille de modification se referme avec lui',
      );
      expect(find.byType(SpotScreen), findsOneWidget);
      final spot = (await SpotRepository(env.db).watchAll().first).single;
      expect(spot.spot.name, 'Zone test');
      expect(spot.parts.single.geometry, isA<SpotPoint>());

      await tester.tap(
        find.descendant(
          of: find.byType(SpotScreen),
          matching: find.byType(ShroomBackButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(ShroomPin),
        findsNWidgets(2),
        reason: 'le spot devient un pin, à côté de la récolte isolée',
      );
      expect(find.text('Zone test (Girolle)'), findsOneWidget);

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets(
    'page spot : annuler l\'éditeur de forme ramène à la feuille sans rien changer',
    (tester) async {
      final env = await _seededEnv();
      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Zone test (Girolle)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cercle'));
      await tester.pumpAndSettle();
      expect(find.byType(SpotShapeScreen), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(SpotShapeScreen),
          matching: find.text('Annuler'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SpotShapeScreen), findsNothing);
      expect(
        find.text('Modifier le spot'),
        findsOneWidget,
        reason: 'la feuille de modification reste ouverte',
      );
      await tester.tap(find.widgetWithText(PrimaryButton, 'Enregistrer'));
      await tester.pumpAndSettle();

      expect(find.text('Modifier le spot'), findsNothing);
      final spot = (await SpotRepository(env.db).watchAll().first).single;
      expect(spot.parts.single.geometry, isA<SpotCircle>());

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets(
    'un spot réduit à un point affiche un pin et son libellé au-dessus',
    (tester) async {
      final db = openTestDatabase();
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
      final pleurote = await speciesRepo.rememberCatalogSpecies(
        fixturePleurote,
      );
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
    expect(find.textContaining('13 octobre'), findsOneWidget);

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

    expect(find.bySemanticsLabel('Retirer le filtre'), findsOneWidget);

    await _disposeApp(tester, env.db);
  });

  testWidgets('sheet de filtre : sélection et retrait du filtre local', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();
    final env = await _seededEnv();

    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Filtrer les spots'));
    await tester.pumpAndSettle();
    expect(find.text('Filtrer par espèce'), findsOneWidget);
    expect(find.text('Toutes'), findsOneWidget);
    expect(find.text('Girolle'), findsOneWidget);

    await tester.tap(find.text('Girolle'));
    await tester.pumpAndSettle();
    expect(
      find.text('Girolle'),
      findsOneWidget,
      reason: 'la puce filtre locale remplace le sheet',
    );
    expect(find.bySemanticsLabel('Retirer le filtre'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Retirer le filtre'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Retirer le filtre'), findsNothing);

    await _disposeApp(tester, env.db);
    semanticsHandle.dispose();
  });

  testWidgets('un spot nommé sans récolte affiche quand même son nom', (
    tester,
  ) async {
    final db = openTestDatabase();
    final spotRepo = SpotRepository(db);
    final photosDir = Directory.systemTemp.createTempSync('shrooom-empty-spot');
    addTearDown(() => photosDir.deleteSync(recursive: true));
    await spotRepo.upsert(
      const SpotPoint(GeoPoint(48.405, 2.701)),
      name: 'Sous les chênes',
    );
    final env = (db: db, speciesId: '', photosDir: photosDir);

    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    expect(
      find.text('Sous les chênes'),
      findsOneWidget,
      reason: 'le nom donné au spot reste visible sans espèce dominante',
    );

    await _disposeApp(tester, env.db);
  });
}
