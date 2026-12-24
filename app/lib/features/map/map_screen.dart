import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/theme/app_colors.dart';
import '../../data/catalog/catalog_favorites_repository.dart';

import '../../data/catalog/catalog_repository.dart';
import '../../data/db/database.dart';
import '../../data/geolocation.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../data/repositories/spot_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_date_format.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_map.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../catalogue/edibility_presentation.dart';
import '../catalogue/status_filter_chips.dart';
import '../harvest/harvest_screen.dart';
import 'map_filters.dart';
import 'map_focus.dart';
import 'map_overlays.dart';
import 'spot_screen.dart';
import 'spot_palette.dart';

bool _spotVisible(SpotWithParts spot, Set<String>? allowed) {
  final speciesId = spot.spot.speciesId;
  return allowed == null || (speciesId != null && allowed.contains(speciesId));
}

bool _isolatedFindVisible(FindWithDetails item, Set<String>? allowed) =>
    item.find.spotId == null &&
    item.find.latitude != null &&
    item.find.longitude != null &&
    speciesAllowed(allowed, [item.find.speciesId]);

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
  int? _appliedFocusId;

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
    final focus = ref.read(mapFocusProvider);
    if (focus != null && focus.id != _appliedFocusId) {
      _appliedFocusId = focus.id;
      _didFitCamera = true;
      _userMoved = true;
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: [for (final point in focus.points) toLatLng(point)],
          padding: const EdgeInsets.all(80),
          maxZoom: 16,
        ),
      );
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
    if (spots == null) return;
    final allowed = _allowedSpecies();
    final tapped = toGeoPoint(point);
    final hits = {
      for (final spot in spots)
        if (_spotVisible(spot, allowed) &&
            spot.parts.any((part) => geometryContains(part.geometry, tapped)))
          spot.spot.id,
    };
    if (hits.isEmpty) return;
    if (hits.length == 1) {
      await _openSpot(hits.single);
      return;
    }
    final shapes = _spotShapes(
      spots: [
        for (final spot in spots)
          if (hits.contains(spot.spot.id)) spot,
      ],
      species: ref.read(speciesProvider).value ?? const <SpeciesEntry>[],
      allowed: allowed,
      l10n: AppLocalizations.of(context),
    );
    await _openGroupSheet([
      for (final id in hits) shapes.firstWhere((shape) => shape.spotId == id),
    ]);
  }

  Future<void> _openGroupSheet(List<SpotShape> group) async {
    final selected = await showModalBottomSheet<SpotShape>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _MapGroupSheet(group: group),
    );
    if (!mounted) return;
    selected?.onTap?.call();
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

  List<SpotShape> _spotShapes({
    required List<SpotWithParts> spots,
    required List<SpeciesEntry> species,
    required Set<String>? allowed,
    required AppLocalizations l10n,
  }) {
    final shapes = <SpotShape>[];
    for (final spot in spots) {
      final speciesId = spot.spot.speciesId;
      if (!_spotVisible(spot, allowed)) continue;
      final speciesEntry = speciesById(species, speciesId);
      final color = colorFor(speciesId, species);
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
            title: label,
            labelAnchor: labelAnchor,
            onTap: () => _openSpot(spot.spot.id),
            spotId: spot.spot.id,
          ),
        );
      }
    }
    return shapes;
  }

  List<SpotShape> _isolatedFindShapes({
    required List<FindWithDetails> finds,
    required Set<String>? allowed,
    required AppLocalizations l10n,
  }) {
    return [
      for (final item in finds)
        if (_isolatedFindVisible(item, allowed))
          SpotShape(
            geometry: SpotPoint(
              GeoPoint(item.find.latitude!, item.find.longitude!),
            ),
            color: AppColors.terra,
            title: l10n.spotLabelWithSpecies(
              item.species.name,
              harvestDay(context, item.find.foundAt),
            ),
            onTap: () => _openHarvest(item.find.id),
          ),
    ];
  }

  List<LatLng> _visiblePoints({
    required List<SpotWithParts> spots,
    required List<FindWithDetails> finds,
    required Set<String>? allowed,
  }) {
    final points = <LatLng>[];
    for (final spot in spots) {
      if (!_spotVisible(spot, allowed)) continue;
      for (final part in spot.parts) {
        points.addAll([
          for (final point in geometryOutline(part.geometry)) toLatLng(point),
        ]);
      }
    }
    for (final item in finds) {
      if (_isolatedFindVisible(item, allowed)) {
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
      _fitRetries = 0;
      _maybeFitCamera();
    });
    ref.listen(mapFocusProvider, (_, _) {
      _didFitCamera = false;
      _fitRetries = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeFitCamera());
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
    final filterSpecies = speciesById(species, filters.speciesId);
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

    final spotShapes = _spotShapes(
      spots: spots,
      species: species,
      allowed: allowed,
      l10n: l10n,
    );
    final findShapes = _isolatedFindShapes(
      finds: finds,
      allowed: allowed,
      l10n: l10n,
    );

    return Scaffold(
      bottomNavigationBar: const ShroomTabBar(),
      body: Stack(
        children: [
          ShroomMap(
            controller: _mapController,
            center: userLocation ?? _defaultCenter,
            zoom: _initialZoom,
            spotShapes: [...spotShapes, ...findShapes],
            userLocation: userLocation,
            onTap: _openSpotAt,
            onOpenGroup: _openGroupSheet,
          ),
          MapOverlays(
            species: species,
            activeFilters: activeFilters,
            onOpenFilters: _openFilterSheet,
            onRecenter: _recenter,
            showNoMatch:
                allowed != null && spotShapes.isEmpty && findShapes.isEmpty,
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
                style: Theme.of(context).textTheme.titleMedium!.copyWith(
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

class _MapGroupSheet extends StatelessWidget {
  const _MapGroupSheet({required this.group});

  final List<SpotShape> group;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              AppLocalizations.of(context).mapGroupTitle,
              style: Theme.of(context).textTheme.titleMedium!
                  .copyWith(fontSize: 16.5),
            ),
          ),
          for (final shape in group)
            _SpeciesSheetOption(
              label: shape.title ?? '',
              color: shape.color,
              onTap: () => Navigator.pop(context, shape),
            ),
        ],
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
              style: Theme.of(context).textTheme.titleMedium!
                  .copyWith(fontSize: 16.5),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: StatusFilterChips(
              status: filters.status,
              onEdibility: controller.selectEdibility,
              onInSeason: controller.toggleInSeason,
              onFavorites: favoritesLoaded
                  ? controller.selectFavoritesOnly
                  : null,
              statusEnabled: catalogLoaded,
              inSeasonEnabled: catalogLoaded,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
            child: Text(
              l10n.mapFilterBySpecies,
              style: Theme.of(context).textTheme.titleMedium!
                  .copyWith(fontSize: 16.5),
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
                color: colorFor(entry.id, species),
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
