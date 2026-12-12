import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/theme/app_colors.dart';
import '../../data/db/database.dart';
import '../../data/geolocation.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../data/repositories/spot_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_map.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../harvest/harvest_screen.dart';
import 'map_overlays.dart';
import 'spot_screen.dart';
import 'spot_palette.dart';

class MapFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? value) => state = value;
}

final mapFilterProvider = NotifierProvider<MapFilter, String?>(MapFilter.new);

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
      filter: ref.read(mapFilterProvider),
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

  void _removeFilter() {
    ref.read(mapFilterProvider.notifier).set(null);
  }

  Future<void> _openSpotAt(LatLng point) async {
    final spots = ref.read(spotsProvider).value;
    final finds = ref.read(findsProvider).value;
    if (spots == null || finds == null) return;
    final filter = ref.read(mapFilterProvider);
    final speciesBySpot = _speciesBySpot(finds);
    final tapped = toGeoPoint(point);
    for (final spot in spots) {
      final visible =
          filter == null ||
          (speciesBySpot[spot.spot.id]?.contains(filter) ?? false);
      if (!visible) continue;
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
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Text(
                  l10n.mapFilterBySpecies,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _SpeciesSheetOption(
                      label: l10n.mapFilterAll,
                      color: null,
                      selected: ref.read(mapFilterProvider) == null,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        ref.read(mapFilterProvider.notifier).set(null);
                      },
                    ),
                    for (final entry in species)
                      if (locatedSpecies.contains(entry.id))
                        _SpeciesSheetOption(
                          label: entry.name,
                          color: SpotPalette.colorFor(entry.id, species),
                          selected: entry.id == ref.read(mapFilterProvider),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            ref.read(mapFilterProvider.notifier).set(entry.id);
                          },
                        ),
                  ],
                ),
              ),
            ],
          ),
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
    final countsBySpot = <String, Map<String, int>>{};
    for (final item in finds) {
      final spotId = item.find.spotId;
      if (spotId == null) continue;
      final counts = countsBySpot.putIfAbsent(spotId, () => <String, int>{});
      counts[item.find.speciesId] = (counts[item.find.speciesId] ?? 0) + 1;
    }
    final dominant = <String, String>{};
    countsBySpot.forEach((spotId, counts) {
      var bestId = '';
      var bestCount = 0;
      for (final entry in counts.entries) {
        if (entry.value > bestCount) {
          bestId = entry.key;
          bestCount = entry.value;
        }
      }
      dominant[spotId] = bestId;
    });
    return dominant;
  }

  SpeciesEntry? _speciesById(List<SpeciesEntry> species, String id) {
    for (final entry in species) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  List<SpotShape> _spotShapes({
    required List<SpotWithParts> spots,
    required Map<String, String> dominantBySpot,
    required Map<String, Set<String>> speciesBySpot,
    required List<SpeciesEntry> species,
    required String? filter,
  }) {
    final shapes = <SpotShape>[];
    for (final spot in spots) {
      final speciesId = dominantBySpot[spot.spot.id];
      if (filter != null &&
          !(speciesBySpot[spot.spot.id]?.contains(filter) ?? false)) {
        continue;
      }
      final speciesEntry = speciesId == null
          ? null
          : _speciesById(species, speciesId);
      final color = speciesId == null
          ? AppColors.muted
          : SpotPalette.colorFor(speciesId, species);
      final label = spot.spot.name ?? speciesEntry?.name;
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
    required String? filter,
  }) {
    return [
      for (final item in finds)
        if (item.find.spotId == null &&
            item.find.latitude != null &&
            item.find.longitude != null &&
            (filter == null || item.find.speciesId == filter))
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
    required String? filter,
  }) {
    final speciesBySpot = _speciesBySpot(finds);
    final points = <LatLng>[];
    for (final spot in spots) {
      if (filter != null &&
          !(speciesBySpot[spot.spot.id]?.contains(filter) ?? false)) {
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
          (filter == null || item.find.speciesId == filter)) {
        points.add(LatLng(item.find.latitude!, item.find.longitude!));
      }
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(spotsProvider, (_, _) => _maybeFitCamera());
    ref.listen(speciesProvider, (_, next) {
      final filter = ref.read(mapFilterProvider);
      final species = next.value;
      if (filter != null &&
          species != null &&
          !species.any((entry) => entry.id == filter)) {
        ref.read(mapFilterProvider.notifier).set(null);
      }
    });
    ref.listen(findsProvider, (_, _) => _maybeFitCamera());
    if (_isMapTab()) {
      ref.listen(currentLocationProvider, (_, _) => _maybeFitCamera());
    }
    ref.listen(mapFilterProvider, (_, _) {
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

    final effectiveFilter = ref.watch(mapFilterProvider);
    final dominantBySpot = _dominantSpeciesBySpot(finds);
    final speciesBySpot = _speciesBySpot(finds);
    final filterSpecies = effectiveFilter == null
        ? null
        : _speciesById(species, effectiveFilter);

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
              filter: effectiveFilter,
            ),
            markers: _isolatedFindMarkers(
              finds: finds,
              filter: effectiveFilter,
            ),
            userLocation: userLocation,
            onTap: _openSpotAt,
          ),
          MapOverlays(
            species: species,
            activeFilterLabel: filterSpecies?.name,
            onOpenFilters: _openFilterSheet,
            onRemoveFilter: _removeFilter,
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
