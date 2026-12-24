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
import 'package:shrooom/data/catalog/catalog_favorites_repository.dart';
import 'package:shrooom/data/catalog/catalog_model.dart';
import 'package:shrooom/data/catalog/catalog_repository.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/geolocation.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/data/repositories/spot_repository.dart';
import 'package:shrooom/features/harvest/harvest_screen.dart';
import 'package:shrooom/features/map/map_filters.dart';
import 'package:shrooom/features/map/map_overlays.dart';
import 'package:shrooom/features/map/map_screen.dart';
import 'package:shrooom/features/map/spot_screen.dart';
import 'package:shrooom/features/map/spot_palette.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/find_card.dart';
import 'package:shrooom/shared/widgets/link_card.dart';
import 'package:shrooom/shared/widgets/shroom_back_button.dart';
import 'package:shrooom/shared/widgets/shroom_map.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

import 'support/catalog_fixtures.dart';
import 'support/widget_test_support.dart';

class _MapTab extends TabIndex {
  @override
  int build() => 2;
}

class _SeededMapFilters extends MapFiltersController {
  _SeededMapFilters(this.initial);

  final MapFilters initial;

  @override
  MapFilters build() => initial;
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

const _girolleEdible = CatalogSpecies(
  id: 'cantharellus-cibarius',
  scientificName: 'Cantharellus cibarius',
  name: CatalogNames(fr: 'Girolle'),
  aliases: [],
  edibility: CatalogEdibility.edible,
  ecology: [],
  season: [10],
);

const _amaniteDeadly = CatalogSpecies(
  id: 'amanita-phalloides',
  scientificName: 'Amanita phalloides',
  name: CatalogNames(fr: 'Amanite phalloïde'),
  aliases: [],
  edibility: CatalogEdibility.deadly,
  ecology: [],
  season: [10],
);

const _pleuroteHorsSaison = CatalogSpecies(
  id: 'pleurotus-ostreatus',
  scientificName: 'Pleurotus ostreatus',
  name: CatalogNames(fr: 'Pleurote en huître'),
  aliases: [],
  edibility: CatalogEdibility.edible,
  ecology: [],
  season: [1],
);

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

typedef _FilterTestEnv = ({
  AppDatabase db,
  String girolleId,
  String amaniteId,
  Directory photosDir,
});

Future<_FilterTestEnv> _seededFilterEnv() async {
  final db = openTestDatabase();
  final speciesRepo = SpeciesRepository(db);
  final spotRepo = SpotRepository(db);
  final photosDir = Directory.systemTemp.createTempSync(
    'shrooom-map-filter-photos',
  );
  addTearDown(() => photosDir.deleteSync(recursive: true));
  final findRepo = FindRepository(db, PhotoStore(photosDir), speciesRepo);

  final girolle = await speciesRepo.rememberCatalogSpecies(_girolleEdible);
  final amanite = await speciesRepo.rememberCatalogSpecies(_amaniteDeadly);
  final pleurote = await speciesRepo.rememberCatalogSpecies(
    _pleuroteHorsSaison,
  );
  final spotGirolle = await spotRepo.upsert(
    const SpotCircle(GeoPoint(48.405, 2.701), 300),
    name: 'Zone girolle',
  );
  final spotPleurote = await spotRepo.upsert(
    const SpotCircle(GeoPoint(48.415, 2.72), 300),
    name: 'Zone pleurote',
  );
  await findRepo.save(
    FindDraft(
      speciesId: girolle.id,
      spotId: spotGirolle.spot.id,
      latitude: 48.405,
      longitude: 2.701,
      foundAt: DateTime(2026, 10, 14),
    ),
  );
  await findRepo.save(
    FindDraft(
      speciesId: pleurote.id,
      spotId: spotPleurote.spot.id,
      latitude: 48.415,
      longitude: 2.72,
      foundAt: DateTime(2026, 10, 14),
    ),
  );
  await findRepo.save(
    FindDraft(
      speciesId: amanite.id,
      latitude: 48.408,
      longitude: 2.706,
      foundAt: DateTime(2026, 10, 13),
    ),
  );

  return (
    db: db,
    girolleId: girolle.id,
    amaniteId: amanite.id,
    photosDir: photosDir,
  );
}

Future<void> _disposeApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  await db.close();
}

Widget _mapApp(
  MapTestEnv env, {
  Widget? home,
  MapFilters? seededFilters,
  List<CatalogSpecies>? catalog,
  int? month,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(env.db),
      photoStoreDirProvider.overrideWithValue(env.photosDir),
      geolocatorProvider.overrideWithValue(const _FakeGeolocation()),
      currentLocationProvider.overrideWith(
        (ref) => Stream.value(const LatLng(48.405, 2.701)),
      ),
      tabIndexProvider.overrideWith(_MapTab.new),
      if (seededFilters != null)
        mapFiltersProvider.overrideWith(() => _SeededMapFilters(seededFilters)),
      if (catalog != null)
        catalogIndexProvider.overrideWith((ref) async => catalog),
      if (month != null) currentMonthProvider.overrideWithValue(month),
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

    expect(colorFor(amanite.id, ordered), AppColors.forest);
    expect(colorFor(cepe.id, ordered), AppColors.ocre);
    expect(colorFor(girolle.id, ordered), AppColors.terra);
    expect(colorFor('unknown', ordered), AppColors.muted);

    final longOrder = List.generate(
      12,
      (i) => SpeciesEntry(id: 's$i', name: 'Espèce $i', nameKey: 'espèce $i'),
    );
    expect(colorFor('s0', longOrder), AppColors.forest);
    expect(
      colorFor('s10', longOrder),
      AppColors.forest,
      reason: 'la palette boucle via modulo',
    );
  });

  test('allowedSpeciesIds : intersection des filtres actifs', () {
    const catalog = [_girolleEdible, _amaniteDeadly, _pleuroteHorsSaison];

    expect(
      allowedSpeciesIds(
        filters: const MapFilters(),
        catalog: catalog,
        favoriteIds: const {},
        month: 10,
      ),
      isNull,
    );
    expect(
      allowedSpeciesIds(
        filters: const MapFilters(speciesId: 'cantharellus-cibarius'),
        catalog: catalog,
        favoriteIds: const {},
        month: 10,
      ),
      {'cantharellus-cibarius'},
    );
    expect(
      allowedSpeciesIds(
        filters: const MapFilters(edibility: CatalogEdibility.edible),
        catalog: catalog,
        favoriteIds: const {},
        month: 10,
      ),
      {'cantharellus-cibarius', 'pleurotus-ostreatus'},
    );
    expect(
      allowedSpeciesIds(
        filters: const MapFilters(inSeason: true),
        catalog: catalog,
        favoriteIds: const {},
        month: 10,
      ),
      {'cantharellus-cibarius', 'amanita-phalloides'},
      reason: 'la pleurote n’est pas de saison en octobre',
    );
    expect(
      allowedSpeciesIds(
        filters: const MapFilters(
          edibility: CatalogEdibility.edible,
          inSeason: true,
          favoritesOnly: true,
        ),
        catalog: catalog,
        favoriteIds: const {'cantharellus-cibarius', 'amanita-phalloides'},
        month: 10,
      ),
      {'cantharellus-cibarius'},
      reason: 'favori, comestible et de saison à la fois',
    );
    expect(
      allowedSpeciesIds(
        filters: const MapFilters(
          speciesId: 'amanita-phalloides',
          edibility: CatalogEdibility.edible,
        ),
        catalog: catalog,
        favoriteIds: const {},
        month: 10,
      ),
      isEmpty,
      reason: 'l’espèce filtrée doit aussi satisfaire le statut',
    );
    expect(
      allowedSpeciesIds(
        filters: const MapFilters(edibility: CatalogEdibility.edible),
        catalog: null,
        favoriteIds: const {},
        month: 10,
      ),
      isNull,
      reason: 'sans catalogue chargé, les filtres statut ne restreignent pas',
    );
  });

  test('MapFiltersController : un statut à la fois, Favoris et De saison cumulables', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(mapFiltersProvider.notifier);

    controller.selectEdibility(CatalogEdibility.edible);
    controller.selectEdibility(CatalogEdibility.deadly);
    expect(
      container.read(mapFiltersProvider).edibility,
      CatalogEdibility.deadly,
      reason: 'un seul statut actif à la fois',
    );
    controller.selectEdibility(CatalogEdibility.deadly);
    expect(
      container.read(mapFiltersProvider).edibility,
      isNull,
      reason: 'retoucher le statut actif le retire',
    );

    controller.selectFavoritesOnly(true);
    controller.toggleInSeason();
    controller.selectSpecies('cantharellus-cibarius');
    final combined = container.read(mapFiltersProvider);
    expect(combined.speciesId, 'cantharellus-cibarius');
    expect(combined.favoritesOnly, isTrue);
    expect(combined.inSeason, isTrue);
    expect(combined.edibility, isNull);

    controller.selectSpecies(null);
    final withoutSpecies = container.read(mapFiltersProvider);
    expect(withoutSpecies.speciesId, isNull);
    expect(withoutSpecies.favoritesOnly, isTrue);
    expect(withoutSpecies.inSeason, isTrue);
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
      reason: 'un spot nommé affiche son nom suivi de son espèce',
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

      await tester.pumpWidget(
        _mapApp(env, seededFilters: MapFilters(speciesId: env.speciesId)),
      );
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
    'filtre espèce : des spots chevauchants gardent chacun leur espèce',
    (tester) async {
      final db = openTestDatabase();
      final speciesRepo = SpeciesRepository(db);
      final spotRepo = SpotRepository(db);
      final photosDir = Directory.systemTemp.createTempSync(
        'shrooom-map-species-spots',
      );
      addTearDown(() => photosDir.deleteSync(recursive: true));
      final findRepo = FindRepository(db, PhotoStore(photosDir), speciesRepo);
      final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      const geometry = SpotCircle(GeoPoint(48.405, 2.701), 300);
      final cepeSpot = await spotRepo.upsert(
        geometry,
        speciesId: cepe.id,
        name: 'Zone cèpes',
      );
      final girolleSpot = await spotRepo.upsert(
        geometry,
        speciesId: girolle.id,
        name: 'Zone girolles',
      );
      expect(girolleSpot.spot.id, isNot(cepeSpot.spot.id));
      for (var i = 0; i < 2; i++) {
        await findRepo.save(
          FindDraft(
            speciesId: cepe.id,
            spotId: cepeSpot.spot.id,
            latitude: 48.405,
            longitude: 2.701,
            foundAt: DateTime(2026, 10, 14),
          ),
        );
      }
      await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          spotId: girolleSpot.spot.id,
          latitude: 48.405,
          longitude: 2.701,
          foundAt: DateTime(2026, 10, 13),
        ),
      );
      final env = (db: db, speciesId: girolle.id, photosDir: photosDir);

      await tester.pumpWidget(
        _mapApp(env, seededFilters: MapFilters(speciesId: env.speciesId)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Zone girolles (Girolle)'), findsOneWidget);
      expect(find.text('Zone cèpes (Cèpe de Bordeaux)'), findsNothing);
      expect(await spotRepo.watchAll().first, hasLength(2));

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
      await tester.binding.setSurfaceSize(const Size(420, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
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
      expect(find.text('Spot'), findsOneWidget, reason: 'type de page');
      expect(find.text('Récoltes'), findsOneWidget);
      expect(
        find.widgetWithText(LinkCard, 'Girolle'),
        findsOneWidget,
        reason: 'la fiche de l\'espèce du spot est accessible',
      );
      expect(
        find.widgetWithText(FindCard, '14 octobre', skipOffstage: false),
        findsOneWidget,
        reason: 'les récoltes du spot sont listées par date',
      );
      expect(
        find.widgetWithText(FindCard, '13 octobre', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('Spots proches'), findsOneWidget);
      expect(
        find.widgetWithText(FindCard, 'Chanterelle'),
        findsOneWidget,
        reason: 'le spot voisin apparaît avec son espèce',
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
        find.descendant(
          of: find.byType(SpotGroupBadge),
          matching: find.text('2'),
        ),
        findsOneWidget,
        reason: 'les récoltes détachées au même endroit sont regroupées',
      );
      expect(find.text('Chanterelle'), findsOneWidget);

      await _disposeApp(tester, env.db);
    },
  );

  testWidgets(
    'page spot : supprimer la dernière récolte referme la page (spot orphelin)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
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

      await tester.tap(find.widgetWithText(FindCard, '14 octobre'));
      await tester.pumpAndSettle();
      expect(find.byType(HarvestScreen), findsOneWidget);
      expect(find.text('Récolte'), findsOneWidget, reason: 'type de page');

      await tester.tap(find.widgetWithText(LinkCard, 'Spot'));
      await tester.pumpAndSettle();
      expect(
        find.byType(HarvestScreen),
        findsNothing,
        reason: 'le lien vers le spot d\'origine revient en arrière',
      );
      expect(find.byType(SpotScreen), findsOneWidget);
      await tester.tap(find.widgetWithText(FindCard, '14 octobre'));
      await tester.pumpAndSettle();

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
    'page spot : la zone se remplace depuis la page du spot, pas la feuille',
    (tester) async {
      final env = await _seededEnv();
      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Zone test (Girolle)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier le spot'), findsOneWidget);
      expect(
        find.text('Zone du spot'),
        findsNothing,
        reason: 'la feuille ne gère plus que le nom et la suppression',
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Modifier la zone'));
      await tester.pumpAndSettle();

      expect(find.byType(SpotShapeScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SpotShapeScreen),
          matching: find.text('Zone du spot'),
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

      expect(find.byType(SpotShapeScreen), findsNothing);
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

  testWidgets('page spot : annuler l\'éditeur de zone ne change rien', (
    tester,
  ) async {
    final env = await _seededEnv();
    await tester.pumpWidget(_mapApp(env));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Zone test (Girolle)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier la zone'));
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
    expect(find.byType(SpotScreen), findsOneWidget);
    final spot = (await SpotRepository(env.db).watchAll().first).single;
    expect(spot.parts.single.geometry, isA<SpotCircle>());

    await _disposeApp(tester, env.db);
  });

  testWidgets(
    'page spot : « Voir sur la carte » filtre sur l\'espèce et centre le spot',
    (tester) async {
      final env = await _seededEnv();
      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Zone test (Girolle)'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Voir sur la carte'));
      await tester.pumpAndSettle();

      expect(find.byType(SpotScreen), findsNothing);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MapScreen)),
      );
      expect(container.read(mapFiltersProvider).speciesId, env.speciesId);
      final camera = MapCamera.of(tester.element(find.byType(TileLayer)));
      expect(camera.center.latitude, closeTo(48.405, 0.0001));
      expect(
        camera.center.longitude,
        closeTo(2.701, 0.0001),
        reason: 'centré sur le spot, pas sur l\'ensemble des récoltes',
      );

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

  testWidgets(
    'des récoltes au même endroit : la pastille ouvre la liste, puis la récolte',
    (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      final db = openTestDatabase();
      final speciesRepo = SpeciesRepository(db);
      final photosDir = Directory.systemTemp.createTempSync('shrooom-group');
      addTearDown(() => photosDir.deleteSync(recursive: true));
      final findRepo = FindRepository(db, PhotoStore(photosDir), speciesRepo);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      for (final day in [12, 13]) {
        await findRepo.save(
          FindDraft(
            speciesId: girolle.id,
            latitude: 48.405,
            longitude: 2.701,
            foundAt: DateTime(2020, 10, day),
          ),
        );
      }
      final env = (db: db, speciesId: girolle.id, photosDir: photosDir);

      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      expect(find.byType(ShroomPin), findsNothing);
      expect(find.bySemanticsLabel('Groupe de 2 repères'), findsOneWidget);
      await tester.tap(find.byType(SpotGroupBadge));
      await tester.pumpAndSettle();
      expect(find.text('À cet endroit'), findsOneWidget);
      expect(find.text('Girolle (12 octobre 2020)'), findsOneWidget);

      await tester.tap(find.text('Girolle (13 octobre 2020)'));
      await tester.pumpAndSettle();
      expect(find.byType(HarvestScreen), findsOneWidget);
      expect(find.textContaining('13 octobre 2020'), findsOneWidget);

      await _disposeApp(tester, env.db);
      semanticsHandle.dispose();
    },
  );

  testWidgets(
    'tap là où deux zones se chevauchent : la liste donne accès aux deux',
    (tester) async {
      final db = openTestDatabase();
      final speciesRepo = SpeciesRepository(db);
      final spotRepo = SpotRepository(db);
      final photosDir = Directory.systemTemp.createTempSync('shrooom-overlap');
      addTearDown(() => photosDir.deleteSync(recursive: true));
      final cepe = await speciesRepo.rememberCatalogSpecies(fixtureCepe);
      final girolle = await speciesRepo.rememberCatalogSpecies(fixtureGirolle);
      const geometry = SpotCircle(GeoPoint(48.405, 2.701), 300);
      await spotRepo.upsert(geometry, speciesId: cepe.id, name: 'Cèpes');
      await spotRepo.upsert(geometry, speciesId: girolle.id, name: 'Girolles');
      final env = (db: db, speciesId: girolle.id, photosDir: photosDir);

      await tester.pumpWidget(_mapApp(env));
      await tester.pumpAndSettle();

      final cepes = find.text('Cèpes (Cèpe de Bordeaux)');
      final girolles = find.text('Girolles (Girolle)');
      expect(
        tester.getRect(cepes).overlaps(tester.getRect(girolles)),
        isFalse,
        reason: 'les deux noms restent lisibles',
      );

      final center = MapCamera.of(tester.element(find.byType(TileLayer)))
          .latLngToScreenOffset(const LatLng(48.405, 2.701));
      await tester.tapAt(center + const Offset(0, 120));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('À cet endroit'), findsOneWidget);

      await tester.tap(girolles.last);
      await tester.pumpAndSettle();
      expect(find.byType(SpotScreen), findsOneWidget);
      expect(girolles, findsOneWidget);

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
    expect(find.text('Filtrer par statut'), findsOneWidget);
    expect(find.text('Filtrer par espèce'), findsOneWidget);
    expect(
      find.text('Toutes'),
      findsNWidgets(2),
      reason: 'une puce statut « Toutes » et une option espèce « Toutes »',
    );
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

  testWidgets('filtre Favoris : seules les espèces favorites restent', (
    tester,
  ) async {
    final env = await _seededFilterEnv();
    await CatalogFavoritesRepository(env.db).toggle(env.girolleId);
    final appEnv = (
      db: env.db,
      speciesId: env.girolleId,
      photosDir: env.photosDir,
    );

    await tester.pumpWidget(
      _mapApp(
        appEnv,
        catalog: const [_girolleEdible, _amaniteDeadly, _pleuroteHorsSaison],
        month: 10,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Zone girolle (Girolle)'), findsOneWidget);
    expect(find.text('Zone pleurote (Pleurote en huître)'), findsOneWidget);
    expect(
      find.byType(ShroomPin),
      findsOneWidget,
      reason: 'l’amanite est un pin isolé',
    );

    await tester.tap(find.bySemanticsLabel('Filtrer les spots'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favoris'));
    await tester.pumpAndSettle();
    expect(
      find.text('Filtrer par statut'),
      findsOneWidget,
      reason: 'toucher une puce statut ne ferme pas le sheet',
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Zone girolle (Girolle)'), findsOneWidget);
    expect(find.text('Zone pleurote (Pleurote en huître)'), findsNothing);
    expect(
      find.byType(ShroomPin),
      findsNothing,
      reason: 'l’amanite n’est pas favorite',
    );
    expect(
      find.text('Favoris'),
      findsOneWidget,
      reason: 'la puce Favoris reste sur la carte',
    );

    await tester.tap(find.bySemanticsLabel('Retirer le filtre'));
    await tester.pumpAndSettle();
    expect(find.text('Zone pleurote (Pleurote en huître)'), findsOneWidget);
    expect(find.byType(ShroomPin), findsOneWidget);
    expect(find.text('Favoris'), findsNothing);

    await _disposeApp(tester, env.db);
  });

  testWidgets('filtre statut : Comestible puis Mortel, un statut à la fois', (
    tester,
  ) async {
    final env = await _seededFilterEnv();
    final appEnv = (
      db: env.db,
      speciesId: env.girolleId,
      photosDir: env.photosDir,
    );

    await tester.pumpWidget(
      _mapApp(
        appEnv,
        catalog: const [_girolleEdible, _amaniteDeadly, _pleuroteHorsSaison],
        month: 10,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Filtrer les spots'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comestible'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Zone girolle (Girolle)'), findsOneWidget);
    expect(find.text('Zone pleurote (Pleurote en huître)'), findsOneWidget);
    expect(
      find.byType(ShroomPin),
      findsNothing,
      reason: 'l’amanite mortelle est masquée',
    );
    expect(
      find.text('Comestible'),
      findsOneWidget,
      reason: 'la puce statut est sur la carte',
    );

    await tester.tap(find.bySemanticsLabel('Filtrer les spots'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mortel'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Zone girolle (Girolle)'), findsNothing);
    expect(find.text('Zone pleurote (Pleurote en huître)'), findsNothing);
    expect(
      find.byType(ShroomPin),
      findsOneWidget,
      reason: 'seule l’amanite mortelle reste',
    );
    expect(find.text('Mortel'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Retirer le filtre'));
    await tester.pumpAndSettle();
    expect(find.text('Zone girolle (Girolle)'), findsOneWidget);
    expect(find.text('Zone pleurote (Pleurote en huître)'), findsOneWidget);
    expect(find.byType(ShroomPin), findsOneWidget);

    await _disposeApp(tester, env.db);
  });

  testWidgets('filtre De saison : cumul avec le statut Comestible', (
    tester,
  ) async {
    final env = await _seededFilterEnv();
    final appEnv = (
      db: env.db,
      speciesId: env.girolleId,
      photosDir: env.photosDir,
    );

    await tester.pumpWidget(
      _mapApp(
        appEnv,
        catalog: const [_girolleEdible, _amaniteDeadly, _pleuroteHorsSaison],
        month: 10,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Filtrer les spots'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('De saison'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comestible'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(
      find.text('Zone girolle (Girolle)'),
      findsOneWidget,
      reason: 'comestible et de saison',
    );
    expect(
      find.text('Zone pleurote (Pleurote en huître)'),
      findsNothing,
      reason: 'comestible mais hors saison',
    );
    expect(
      find.byType(ShroomPin),
      findsNothing,
      reason: 'de saison mais mortelle',
    );

    final comestibleChip = find.ancestor(
      of: find.text('Comestible'),
      matching: find.byType(MapFilterChip),
    );
    await tester.tap(
      find.descendant(
        of: comestibleChip,
        matching: find.bySemanticsLabel('Retirer le filtre'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byType(ShroomPin),
      findsOneWidget,
      reason: 'l’amanite de saison revient sans le statut Comestible',
    );
    expect(
      find.text('Zone pleurote (Pleurote en huître)'),
      findsNothing,
      reason: 'De saison est toujours actif',
    );

    await tester.tap(find.bySemanticsLabel('Retirer le filtre'));
    await tester.pumpAndSettle();
    expect(find.text('Zone pleurote (Pleurote en huître)'), findsOneWidget);

    await _disposeApp(tester, env.db);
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
      reason: 'le nom donné au spot reste visible sans espèce',
    );

    await _disposeApp(tester, env.db);
  });

  testWidgets('filtres sans résultat : message « aucun spot »', (tester) async {
    final env = await _seededEnv();

    await tester.pumpWidget(
      _mapApp(
        env,
        catalog: [fixtureGirolle],
        seededFilters: const MapFilters(edibility: CatalogEdibility.deadly),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aucun spot ne correspond aux filtres.'), findsOneWidget);

    await _disposeApp(tester, env.db);
  });

  testWidgets('filtre avec résultats : pas de message « aucun spot »', (
    tester,
  ) async {
    final env = await _seededEnv();

    await tester.pumpWidget(
      _mapApp(env, seededFilters: MapFilters(speciesId: env.speciesId)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aucun spot ne correspond aux filtres.'), findsNothing);

    await _disposeApp(tester, env.db);
  });
}
