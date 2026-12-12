import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/theme/app_colors.dart';
import '../../data/catalog/catalog_favorites_repository.dart';
import '../../data/catalog/catalog_model.dart';
import '../../data/catalog/catalog_repository.dart';
import '../../data/db/database.dart';
import '../../data/geolocation.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../data/repositories/spot_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_map.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../catalogue/edibility_presentation.dart';
import '../harvest/harvest_screen.dart';
import 'map_filters.dart';
import 'map_overlays.dart';
import 'spot_screen.dart';
import 'spot_palette.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const _defaultCenter = LatLng(46.6, 2.45);
  static const _initialZoom = 5.0;
  static const _recenterZoom = 16.0;

  static const _gestureSources = {
    MapEventSource.dragStart,
    MapEventSource.onDrag,
    MapEventSource.dragEnd,
    MapEventSource.multiFingerGestureStart,
    MapEventSource.onMultiFinger,
    MapEventSource.multiFingerEnd,
    MapEventSource.flingAnimationController,
    MapEventSource.doubleTapZoomAnimationController,
    MapEventSource.doubleTapHold,
    MapEventSource.scrollWheel,
    MapEventSource.keyboard,
    MapEventSource.cursorKeyboardRotation,
  };

  final MapController _mapController = MapController();
  bool _everShown = false;
  bool _userMoved = false;
  bool _didFitCamera = false;
  int _fitRetries = 0;

  static const _maxFitRetries = 30;

  bool _hasMapSize() {
    try {
      final size = _mapController.camera.nonRotatedSize;
      return size.width.isFinite && size.height.isFinite && size > Size.zero;
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _mapController.mapEventStream.listen((event) {
      if (event.source == MapEventSource.nonRotatedSizeChange &&
          !_userMoved &&
          _didFitCamera) {
        _didFitCamera = false;
        _fitRetries = 0;
        WidgetsBinding.instance.addPostFrameCallback((_) => _maybeFitCamera());
      }
      if (_gestureSources.contains(event.source)) _userMoved = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeFitCamera());
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _maybeFitCamera() {
    if (!mounted || _didFitCamera) return;
    final spots = ref.read(spotsProvider).value;
    final finds = ref.read(findsProvider).value;
    final location = _isMapTab()
        ? ref.read(currentLocationProvider)
        : const AsyncValue<LatLng?>.loading();
    if (spots == null || finds == null) return;
    if (!_hasMapSize()) {
      if (_fitRetries < _maxFitRetries) {
        _fitRetries++;
        WidgetsBinding.instance.addPostFrameCallback((_) => _maybeFitCamera());
      }
      return;
    }
    if (_userMoved) {
      _didFitCamera = true;
      return;
    }

    final visiblePoints = _visiblePoints(
      spots: spots,
      finds: finds,
      allowed: _allowedSpecies(),
    );
    if (visiblePoints.isNotEmpty) {
      _didFitCamera = true;
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: visiblePoints,
          padding: const EdgeInsets.all(80),
          maxZoom: 16,
        ),
      );
    } else if (location.value != null) {
      _didFitCamera = true;
      _mapController.move(location.value!, _initialZoom);
    }
  }

  bool _isMapTab() => ref.watch(tabIndexProvider) == 2;

  Future<void> _recenter() async {
    ref.invalidate(currentLocationProvider);
    final location = await ref.read(currentLocationProvider.future);
    if (!mounted) return;
    if (location == null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).mapLocationUnavailable),
        ),
      );
      return;
    }
    _mapController.move(location, _recenterZoom);
  }

  Set<String>? _allowedSpecies() => allowedSpeciesIds(
    filters: ref.read(mapFiltersProvider),
    catalog: ref.read(catalogIndexProvider).value,
    favoriteIds: ref.read(catalogFavoriteIdsProvider).value ?? const <String>{},
    month: ref.read(currentMonthProvider),
  );

  Future<void> _openSpotAt(LatLng point) async {
    final spots = ref.read(spotsProvider).value;
    final finds = ref.read(findsProvider).value;
    if (spots == null || finds == null) return;
    final allowed = _allowedSpecies();
    final speciesBySpot = _speciesBySpot(finds);
    final tapped = toGeoPoint(point);
    for (final spot in spots) {
      if (!speciesAllowed(
        allowed,
        speciesBySpot[spot.spot.id] ?? const <String>{},
      )) {
        continue;
      }
      if (spot.parts.any((part) => geometryContains(part.geometry, tapped))) {
        await _openSpot(spot.spot.id);
        return;
      }
    }
  }

  Future<void> _openSpot(String spotId) async {
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => SpotScreen(spotId: spotId)));
  }

  Future<void> _openHarvest(String findId) async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => HarvestScreen(findId: findId)),
    );
  }

  Future<void> _openFilterSheet() async {
    final species = ref.read(speciesProvider).value ?? const <SpeciesEntry>[];
    final finds = ref.read(findsProvider).value ?? const <FindWithDetails>[];
    final locatedSpecies = {
      for (final item in finds)
        if (item.find.spotId != null ||
            (item.find.latitude != null && item.find.longitude != null))
          item.find.speciesId,
    };
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return _MapFilterSheet(
          species: species,
          locatedSpecies: locatedSpecies,
          catalogLoaded: ref.read(catalogIndexProvider).hasValue,
          favoritesLoaded: ref.read(catalogFavoriteIdsProvider).hasValue,
        );
      },
    );
  }

  Map<String, Set<String>> _speciesBySpot(List<FindWithDetails> finds) {
    final bySpot = <String, Set<String>>{};
    for (final item in finds) {
      final spotId = item.find.spotId;
      if (spotId == null) continue;
      (bySpot[spotId] ??= <String>{}).add(item.find.speciesId);
    }
    return bySpot;
  }

  Map<String, String> _dominantSpeciesBySpot(List<FindWithDetails> finds) {
    final dominant = <String, String>{};
    for (final spotId in _spotIds(finds)) {
      final speciesId = SpotPalette.dominantSpeciesId(spotId, finds);
      if (speciesId != null) dominant[spotId] = speciesId;
    }
    return dominant;
  }

  Set<String> _spotIds(List<FindWithDetails> finds) => {
    for (final item in finds)
      if (item.find.spotId != null) item.find.spotId!,
  };

  List<SpotShape> _spotShapes({
    required List<SpotWithParts> spots,
    required Map<String, String> dominantBySpot,
    required Map<String, Set<String>> speciesBySpot,
    required List<SpeciesEntry> species,
    required Set<String>? allowed,
    required AppLocalizations l10n,
  }) {
    final shapes = <SpotShape>[];
    for (final spot in spots) {
      final speciesId = dominantBySpot[spot.spot.id];
      if (!speciesAllowed(
        allowed,
        speciesBySpot[spot.spot.id] ?? const <String>{},
      )) {
        continue;
      }
      final speciesEntry = SpotPalette.speciesById(species, speciesId);
      final color = SpotPalette.colorFor(speciesId ?? '', species);
      final label = spotLabel(l10n, spot, speciesEntry);
      final labelAnchor = boundingBoxCenter(
        spot.parts.map((part) => part.geometry).toList(),
      );
      for (var i = 0; i < spot.parts.length; i++) {
        shapes.add(
          SpotShape(
            geometry: spot.parts[i].geometry,
            color: color,
            label: i == 0 ? label : null,
            labelAnchor: labelAnchor,
            onTap: () => _openSpot(spot.spot.id),
            spotId: spot.spot.id,
          ),
        );
      }
    }
    return shapes;
  }

  List<Marker> _isolatedFindMarkers({
    required List<FindWithDetails> finds,
    required Set<String>? allowed,
  }) {
    return [
      for (final item in finds)
        if (item.find.spotId == null &&
            item.find.latitude != null &&
            item.find.longitude != null &&
            speciesAllowed(allowed, [item.find.speciesId]))
          Marker(
            point: LatLng(item.find.latitude!, item.find.longitude!),
            width: 32,
            height: 32,
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: () => _openHarvest(item.find.id),
              child: const ShroomPin(color: AppColors.terra, size: 32),
            ),
          ),
    ];
  }

  List<LatLng> _visiblePoints({
    required List<SpotWithParts> spots,
    required List<FindWithDetails> finds,
    required Set<String>? allowed,
  }) {
    final speciesBySpot = _speciesBySpot(finds);
    final points = <LatLng>[];
    for (final spot in spots) {
      if (!speciesAllowed(
        allowed,
        speciesBySpot[spot.spot.id] ?? const <String>{},
      )) {
        continue;
      }
      for (final part in spot.parts) {
        switch (part.geometry) {
          case SpotPoint(:final center):
            points.add(LatLng(center.latitude, center.longitude));
          case SpotCircle(:final center):
            points.add(LatLng(center.latitude, center.longitude));
          case SpotArea(points: final vertices):
            points.addAll([
              for (final vertex in vertices)
                LatLng(vertex.latitude, vertex.longitude),
            ]);
        }
      }
    }
    for (final item in finds) {
      if (item.find.spotId == null &&
          item.find.latitude != null &&
          item.find.longitude != null &&
          speciesAllowed(allowed, [item.find.speciesId])) {
        points.add(LatLng(item.find.latitude!, item.find.longitude!));
      }
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(spotsProvider, (_, _) => _maybeFitCamera());
    ref.listen(speciesProvider, (_, next) {
      final speciesId = ref.read(mapFiltersProvider).speciesId;
      final species = next.value;
      if (speciesId != null &&
          species != null &&
          !species.any((entry) => entry.id == speciesId)) {
        ref.read(mapFiltersProvider.notifier).selectSpecies(null);
      }
    });
    ref.listen(findsProvider, (_, _) => _maybeFitCamera());
    if (_isMapTab()) {
      ref.listen(currentLocationProvider, (_, _) => _maybeFitCamera());
    }
    ref.listen(mapFiltersProvider, (_, _) {
      _userMoved = false;
      _didFitCamera = false;
      _maybeFitCamera();
    });

    final spots = ref.watch(spotsProvider).value ?? const <SpotWithParts>[];
    final finds = ref.watch(findsProvider).value ?? const <FindWithDetails>[];
    final species = ref.watch(speciesProvider).value ?? const <SpeciesEntry>[];
    final showMap = _isMapTab();
    if (!showMap && !_everShown) {
      return const Scaffold(body: SizedBox.expand());
    }
    if (showMap) _everShown = true;
    final userLocation = showMap
        ? ref.watch(currentLocationProvider).value
        : null;

    final filters = ref.watch(mapFiltersProvider);
    final catalog = ref.watch(catalogIndexProvider).value;
    final favoriteIds =
        ref.watch(catalogFavoriteIdsProvider).value ?? const <String>{};
    final month = ref.watch(currentMonthProvider);
    final allowed = allowedSpeciesIds(
      filters: filters,
      catalog: catalog,
      favoriteIds: favoriteIds,
      month: month,
    );
    final dominantBySpot = _dominantSpeciesBySpot(finds);
    final speciesBySpot = _speciesBySpot(finds);
    final filterSpecies = SpotPalette.speciesById(species, filters.speciesId);
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(mapFiltersProvider.notifier);
    final activeFilters = <MapFilterChipData>[
      if (filterSpecies != null)
        MapFilterChipData(
          label: filterSpecies.name,
          leading: const ShroomIcon(
            'mushroom',
            size: 17,
            color: AppColors.forest,
          ),
          onRemove: () => controller.selectSpecies(null),
        ),
      if (filters.favoritesOnly)
        MapFilterChipData(
          label: l10n.catalogueFilterFavorites,
          leading: const Icon(
            Icons.star_rounded,
            size: 17,
            color: AppColors.ocreInk,
          ),
          onRemove: () => controller.selectFavoritesOnly(false),
        ),
      if (filters.edibility case final edibility?)
        MapFilterChipData(
          label: edibilityLabel(l10n, edibility),
          onRemove: () => controller.selectEdibility(null),
        ),
      if (filters.inSeason)
        MapFilterChipData(
          label: l10n.catalogueFilterInSeason,
          onRemove: controller.toggleInSeason,
        ),
    ];

    return Scaffold(
      bottomNavigationBar: const ShroomTabBar(),
      body: Stack(
        children: [
          ShroomMap(
            controller: _mapController,
            center: userLocation ?? _defaultCenter,
            zoom: _initialZoom,
            spotShapes: _spotShapes(
              spots: spots,
              dominantBySpot: dominantBySpot,
              speciesBySpot: speciesBySpot,
              species: species,
              allowed: allowed,
              l10n: l10n,
            ),
            markers: _isolatedFindMarkers(finds: finds, allowed: allowed),
            userLocation: userLocation,
            onTap: _openSpotAt,
          ),
          MapOverlays(
            species: species,
            activeFilters: activeFilters,
            onOpenFilters: _openFilterSheet,
            onRecenter: _recenter,
          ),
        ],
      ),
    );
  }
}

class _SpeciesSheetOption extends StatelessWidget {
  const _SpeciesSheetOption({
    required this.label,
    required this.color,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final Color? color;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          spacing: 12,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Center(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.forest : AppColors.ink,
                ),
              ),
            ),
            if (selected)
              const ShroomIcon('check', size: 20, color: AppColors.forest),
          ],
        ),
      ),
    );
  }
}

class _MapFilterSheet extends ConsumerWidget {
  const _MapFilterSheet({
    required this.species,
    required this.locatedSpecies,
    required this.catalogLoaded,
    required this.favoritesLoaded,
  });

  final List<SpeciesEntry> species;
  final Set<String> locatedSpecies;
  final bool catalogLoaded;
  final bool favoritesLoaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final filters = ref.watch(mapFiltersProvider);
    final controller = ref.read(mapFiltersProvider.notifier);
    return SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              l10n.mapFilterByStatus,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: _StatusChips(
              filters: filters,
              catalogLoaded: catalogLoaded,
              onEdibility: controller.selectEdibility,
              onInSeason: controller.toggleInSeason,
              onFavorites: favoritesLoaded
                  ? controller.selectFavoritesOnly
                  : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
            child: Text(
              l10n.mapFilterBySpecies,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          _SpeciesSheetOption(
            label: l10n.mapFilterAll,
            color: null,
            selected: filters.speciesId == null,
            onTap: () {
              Navigator.pop(context);
              controller.selectSpecies(null);
            },
          ),
          for (final entry in species)
            if (locatedSpecies.contains(entry.id))
              _SpeciesSheetOption(
                label: entry.name,
                color: SpotPalette.colorFor(entry.id, species),
                selected: entry.id == filters.speciesId,
                onTap: () {
                  Navigator.pop(context);
                  controller.selectSpecies(entry.id);
                },
              ),
        ],
      ),
    );
  }
}

class _StatusChips extends StatelessWidget {
  const _StatusChips({
    required this.filters,
    required this.catalogLoaded,
    required this.onEdibility,
    required this.onInSeason,
    this.onFavorites,
  });

  final MapFilters filters;
  final bool catalogLoaded;
  final ValueChanged<CatalogEdibility?> onEdibility;
  final VoidCallback onInSeason;
  final ValueChanged<bool>? onFavorites;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chips = [
      (null, l10n.catalogueFilterAll),
      (CatalogEdibility.edible, l10n.edibilityEdible),
      (CatalogEdibility.poisonous, l10n.edibilityPoisonous),
      (CatalogEdibility.deadly, l10n.edibilityDeadly),
      (CatalogEdibility.disputed, l10n.edibilityDisputed),
      (CatalogEdibility.unknown, l10n.edibilityUnknown),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilterChip(
          avatar: const Icon(Icons.star_outline_rounded, size: 18),
          label: Text(l10n.catalogueFilterFavorites),
          selected: filters.favoritesOnly,
          showCheckmark: false,
          onSelected: onFavorites,
        ),
        for (final (edibility, label) in chips)
          FilterChip(
            label: Text(label),
            selected: filters.edibility == edibility,
            showCheckmark: false,
            onSelected: catalogLoaded ? (_) => onEdibility(edibility) : null,
          ),
        FilterChip(
          label: Text(l10n.catalogueFilterInSeason),
          selected: filters.inSeason,
          showCheckmark: false,
          onSelected: catalogLoaded ? (_) => onInSeason() : null,
        ),
      ],
    );
  }
}
