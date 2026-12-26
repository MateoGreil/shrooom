import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/theme/app_colors.dart';
import '../../data/geolocation.dart';
import '../../data/providers.dart';
import '../../data/repositories/spot_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/geo_utils.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_date_format.dart';
import '../../shared/widgets/dashed_border.dart';
import '../../shared/widgets/flow_footer.dart';
import '../../shared/widgets/location_card.dart';
import '../../shared/widgets/segmented_control.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_map.dart';
import 'record_controller.dart';
import 'record_step_scaffold.dart';

const LatLng defaultRecordCenter = LatLng(48.405, 2.701);
const double _locatedZoom = 16;
const double _defaultZoom = 13;
const double _precisionCircleSize = 92;
const double _handleHitRadius = 28;

class RecordStepLocation extends ConsumerStatefulWidget {
  const RecordStepLocation({
    super.key,
    required this.onCancel,
    this.cancelLabel,
    required this.onSaved,
    this.onConfirm,
    this.saveLabel,
    this.saveErrorLabel,
    this.title,
    this.subtitle,
    this.initialGeometry,
    this.editedSpotId,
    this.canRemoveLocation = true,
    this.pinOnly = false,
  });

  final VoidCallback onCancel;
  final String? cancelLabel;
  final VoidCallback onSaved;
  final Future<void> Function(bool skipLocation)? onConfirm;
  final String? saveLabel;
  final String? saveErrorLabel;
  final String? title;
  final String? subtitle;
  final SpotGeometry? initialGeometry;
  final String? editedSpotId;
  final bool canRemoveLocation;
  final bool pinOnly;

  @override
  ConsumerState<RecordStepLocation> createState() => _RecordStepLocationState();
}

class _RecordStepLocationState extends ConsumerState<RecordStepLocation> {
  static const _maxFitRetries = 30;

  final MapController _mapController = MapController();
  bool _scrollLocked = false;
  bool _saving = false;
  int _fitRetries = 0;

  RecordController get _controller =>
      ref.read(recordControllerProvider.notifier);

  bool _usesPhotoLocations(RecordDraft draft) =>
      widget.onConfirm == null &&
      !widget.pinOnly &&
      widget.initialGeometry == null &&
      draft.usesPhotoLocations;

  @override
  void initState() {
    super.initState();
    if (widget.pinOnly) {
      Future.microtask(() {
        if (mounted) _controller.setLocationMode(LocationMode.pin);
      });
    }
    final initialGeometry = widget.initialGeometry;
    if (initialGeometry != null) {
      Future.microtask(() {
        if (!mounted) return;
        ref
            .read(recordControllerProvider.notifier)
            .loadGeometry(initialGeometry);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitToGeometry());
    }
    ref.listenManual<AsyncValue<LatLng?>>(currentLocationProvider, (_, next) {
      if (next.isLoading) return;
      final here = next.value;
      if (here == null) return;
      Future.microtask(() {
        if (mounted) {
          final draft = ref.read(recordControllerProvider);
          if (draft.pin == null && !_usesPhotoLocations(draft)) {
            _controller.setPin(here);
          }
        }
      });
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  bool _hasMapSize() {
    try {
      final size = _mapController.camera.nonRotatedSize;
      return size.width.isFinite && size.height.isFinite && size > Size.zero;
    } catch (_) {
      return false;
    }
  }

  void _fitToGeometry() {
    final geometry = widget.initialGeometry;
    if (!mounted || geometry == null) return;
    if (!_hasMapSize()) {
      if (_fitRetries < _maxFitRetries) {
        _fitRetries++;
        WidgetsBinding.instance.addPostFrameCallback((_) => _fitToGeometry());
      }
      return;
    }
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: [
          for (final point in geometryOutline(geometry)) toLatLng(point),
        ],
        padding: const EdgeInsets.all(60),
        maxZoom: _locatedZoom,
      ),
    );
  }

  void _setScrollLocked(bool locked) {
    if (_scrollLocked != locked) setState(() => _scrollLocked = locked);
  }

  void _ensureNotSkipped() {
    if (ref.read(recordControllerProvider).locationSkipped) {
      _controller.unskipLocation();
    }
  }

  void _changeMode(LocationMode mode) {
    _ensureNotSkipped();
    _controller.setLocationMode(mode);
  }

  void _movePin(LatLng point) {
    _ensureNotSkipped();
    _controller.setPin(point);
  }

  void _moveRadiusHandle(LatLng center, LatLng handle) {
    _ensureNotSkipped();
    _controller.setCircleRadius(
      distanceMeters(
        center.latitude,
        center.longitude,
        handle.latitude,
        handle.longitude,
      ),
    );
  }

  void _addPolygonPoint(LatLng point, List<LatLng> existing) {
    if (_isNearAny(point, existing)) return;
    _ensureNotSkipped();
    _controller.addPolygonPoint(point);
  }

  void _movePolygonPoint(int index, LatLng point) {
    _ensureNotSkipped();
    _controller.replacePolygonPoint(index, point);
  }

  bool _isNearAny(LatLng point, List<LatLng> others) {
    if (others.isEmpty) return false;
    final camera = _mapController.camera;
    final tapped = camera.latLngToScreenOffset(point);
    return others.any(
      (p) =>
          (camera.latLngToScreenOffset(p) - tapped).distance <=
          _handleHitRadius,
    );
  }

  Future<void> _recenter() async {
    ref.invalidate(currentLocationProvider);
    var here = await ref.read(currentLocationProvider.future);
    if (here == null || !mounted) return;
    _mapController.move(
      here,
      math.max(_mapController.camera.zoom, _locatedZoom),
    );
  }

  Future<void> _removeLocation() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.editRemoveLocation),
        content: Text(l10n.editRemoveLocationConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.terraInk),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.editRemoveLocation),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _save(skipLocation: true);
  }

  Future<void> _save({bool skipLocation = false}) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (skipLocation) _controller.skipLocation();
    setState(() => _saving = true);
    try {
      await (widget.onConfirm != null
          ? widget.onConfirm!(skipLocation)
          : _controller.save());
      if (mounted) widget.onSaved();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(widget.saveErrorLabel ?? l10n.recordSaveError)),
      );
    }
  }

  String _subtitle(AppLocalizations l10n, RecordDraft draft) {
    if (_usesPhotoLocations(draft)) {
      return switch (draft.locationMode) {
        LocationMode.pin => l10n.recordPhotoPinSubtitle,
        LocationMode.circle => l10n.recordPhotoCircleSubtitle,
        LocationMode.polygon => l10n.recordPhotoPolygonSubtitle,
      };
    }
    return switch (draft.locationMode) {
      LocationMode.pin => l10n.recordStep3PinSubtitle,
      LocationMode.circle => l10n.recordStep3CircleSubtitle,
      LocationMode.polygon => l10n.recordStep3PolygonSubtitle,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(recordControllerProvider);
    final photoLocations = _usesPhotoLocations(draft);
    final draftReady = draft.hasLocation || draft.locationSkipped;
    final locationAsync = ref.watch(currentLocationProvider);
    final userLocation = locationAsync.value;
    final waitingForLocation =
        locationAsync.isLoading &&
        !photoLocations &&
        draft.pin == null &&
        widget.initialGeometry == null;
    final savingWithoutLocation =
        widget.onConfirm == null || widget.canRemoveLocation;

    return RecordStepScaffold(
      step: 2,
      showProgress: widget.onConfirm == null,
      title: widget.title ?? l10n.recordStep3Title,
      subtitle:
          widget.subtitle ??
          (widget.onConfirm != null
              ? l10n.editLocationSubtitle
              : _subtitle(l10n, draft)),
      onCancel: widget.onCancel,
      cancelLabel: widget.cancelLabel,
      physics: _scrollLocked ? const NeverScrollableScrollPhysics() : null,
      footer: FlowFooter(
        label: widget.saveLabel ?? l10n.recordSave,
        icon: 'check',
        onPressed: _saving || !draftReady ? null : _save,
      ),
      children: [
        if (!widget.pinOnly) ...[
          SegmentedControl<LocationMode>(
            segments: [
              Segment(value: LocationMode.pin, label: l10n.locationModePin),
              Segment(
                value: LocationMode.circle,
                label: l10n.locationModeCircle,
              ),
              Segment(
                value: LocationMode.polygon,
                label: l10n.locationModePolygon,
              ),
            ],
            selected: draft.locationMode,
            onChanged: _changeMode,
          ),
          const SizedBox(height: 14),
        ],
        Listener(
          onPointerDown: (_) => _setScrollLocked(true),
          onPointerUp: (_) => _setScrollLocked(false),
          onPointerCancel: (_) => _setScrollLocked(false),
          child: _MapFrame(
            child: waitingForLocation
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.forest,
                      ),
                    ),
                  )
                : Stack(
                    children: [
                      Positioned.fill(child: _buildMap(draft, userLocation)),
                      if (!photoLocations &&
                          draft.locationMode == LocationMode.polygon &&
                          draft.polygonPoints.isNotEmpty)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: _UndoPointButton(
                            label: l10n.semanticsUndoPoint,
                            onTap: _controller.undoLastPolygonPoint,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        _buildLocationCard(l10n, draft, userLocation),
        const SizedBox(height: 6),
        if (savingWithoutLocation)
          Center(
            child: TextButton(
              onPressed: _saving
                  ? null
                  : (widget.onConfirm != null
                        ? _removeLocation
                        : () => _save(skipLocation: true)),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.terraInk,
                textStyle: const TextStyle(
                  fontFamily: AppTheme.uiFont,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: Text(
                widget.onConfirm != null
                    ? l10n.editRemoveLocation
                    : l10n.recordSkipLocation,
              ),
            ),
          ),
        if (savingWithoutLocation) ...[
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: ShroomIcon('map', size: 15, color: AppColors.muted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.recordNoLocationNote,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: AppColors.muted,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildMap(RecordDraft draft, LatLng? userLocation) {
    final photoLocations = _usesPhotoLocations(draft);
    final initialCenter = geometryCenter(widget.initialGeometry);
    final draftCenter = draft.locationCenter;
    final anchor = photoLocations
        ? (draftCenter == null ? userLocation : toLatLng(draftCenter))
        : draft.pin ??
              (initialCenter == null ? null : toLatLng(initialCenter)) ??
              userLocation;
    return ShroomMap(
      controller: _mapController,
      center: anchor ?? defaultRecordCenter,
      zoom: anchor != null ? _locatedZoom : _defaultZoom,
      initialCameraFit: photoLocations && draft.locationPoints.isNotEmpty
          ? CameraFit.coordinates(
              coordinates: draft.locationPoints,
              padding: const EdgeInsets.all(60),
              maxZoom: _locatedZoom,
            )
          : null,
      userLocation: userLocation,
      spotShapes: [
        ..._spotShapes(draft),
        for (final spot
            in ref.watch(spotsProvider).value ?? const <SpotWithParts>[])
          if (spot.spot.id != widget.editedSpotId)
            for (final part in spot.parts)
              SpotShape(
                geometry: part.geometry,
                color: AppColors.muted,
                spotId: 'existing-${spot.spot.id}',
              ),
      ],
      markers: _markers(draft),
      handles: _handles(draft),
      extraLayers: _extraLayers(draft),
      onTap: (point) {
        if (photoLocations) {
          _addLocationPoint(point);
          return;
        }
        switch (draft.locationMode) {
          case LocationMode.pin || LocationMode.circle:
            _movePin(point);
          case LocationMode.polygon:
            _addPolygonPoint(point, draft.polygonPoints);
        }
      },
    );
  }

  LatLng _radiusHandlePoint(LatLng center, double radiusMeters) {
    return LatLng(
      center.latitude,
      center.longitude +
          radiusMeters / metersPerDegreeLongitude(center.latitude),
    );
  }

  void _addLocationPoint(LatLng point) {
    _ensureNotSkipped();
    _controller.addLocationPoint(point);
  }

  List<SpotShape> _spotShapes(RecordDraft draft) {
    if (_usesPhotoLocations(draft)) {
      return [
        for (final geometry in draft.locationGeometries)
          if (geometry is! SpotPoint) SpotShape(geometry: geometry),
      ];
    }
    final pin = draft.pin;
    return switch (draft.locationMode) {
      LocationMode.pin => const [],
      LocationMode.circle => [
        if (pin != null)
          SpotShape(
            geometry: SpotCircle(toGeoPoint(pin), draft.circleRadiusMeters),
          ),
      ],
      LocationMode.polygon => [
        if (draft.polygonPoints.length >= 3)
          SpotShape(
            geometry: SpotArea([
              for (final p in draft.polygonPoints) toGeoPoint(p),
            ]),
          ),
      ],
    };
  }

  List<Marker> _markers(RecordDraft draft) {
    if (_usesPhotoLocations(draft)) {
      final l10n = AppLocalizations.of(context);
      return [
        for (var i = 0; i < draft.locationPoints.length; i++)
          Marker(
            key: ValueKey('record-location-point-$i'),
            point: draft.locationPoints[i],
            width: 46,
            height: 46,
            child: _RemovableLocationPoint(
              label: l10n.semanticsRemoveLocationPoint,
              onTap: () => _controller.removeLocationPoint(i),
            ),
          ),
      ];
    }
    final pin = draft.pin;
    if (pin == null || draft.locationMode == LocationMode.polygon) {
      return const [];
    }
    return [
      Marker(
        point: pin,
        width: 40,
        height: 40,
        alignment: Alignment.topCenter,
        child: const ShroomPin(),
      ),
    ];
  }

  List<DraggableHandle> _handles(RecordDraft draft) {
    if (_usesPhotoLocations(draft)) return const [];
    final pin = draft.pin;
    switch (draft.locationMode) {
      case LocationMode.pin:
        return [
          if (pin != null) DraggableHandle(point: pin, onMoved: _movePin),
        ];
      case LocationMode.circle:
        if (pin == null) return const [];
        return [
          DraggableHandle(point: pin, onMoved: _movePin),
          DraggableHandle(
            point: _radiusHandlePoint(pin, draft.circleRadiusMeters),
            onMoved: (point) => _moveRadiusHandle(pin, point),
          ),
        ];
      case LocationMode.polygon:
        return [
          for (var i = 0; i < draft.polygonPoints.length; i++)
            DraggableHandle(
              point: draft.polygonPoints[i],
              onMoved: (point) => _movePolygonPoint(i, point),
            ),
        ];
    }
  }

  List<Widget> _extraLayers(RecordDraft draft) {
    if (_usesPhotoLocations(draft)) {
      if (draft.locationSkipped ||
          draft.locationMode != LocationMode.polygon ||
          draft.locationGeometries.isNotEmpty ||
          draft.locationPoints.length < 2) {
        return const [];
      }
      return [
        PolylineLayer(
          polylines: [
            Polyline(
              points: draft.locationPoints,
              color: AppColors.forest,
              strokeWidth: 2,
            ),
          ],
        ),
      ];
    }
    final pin = draft.pin;
    switch (draft.locationMode) {
      case LocationMode.pin:
        if (pin == null) return const [];
        return [
          MarkerLayer(
            markers: [
              Marker(
                point: pin,
                width: _precisionCircleSize,
                height: _precisionCircleSize,
                child: const IgnorePointer(
                  child: CustomPaint(
                    painter: DashedCirclePainter(
                      color: AppColors.terra,
                      strokeWidth: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ];
      case LocationMode.circle:
        if (pin == null) return const [];
        return [
          PolylineLayer(
            polylines: [
              Polyline(
                points: [
                  pin,
                  _radiusHandlePoint(pin, draft.circleRadiusMeters),
                ],
                color: AppColors.forest,
                strokeWidth: 2,
                pattern: StrokePattern.dashed(segments: const [6, 6]),
              ),
            ],
          ),
        ];
      case LocationMode.polygon:
        if (draft.polygonPoints.length != 2) return const [];
        return [
          PolylineLayer(
            polylines: [
              Polyline(
                points: draft.polygonPoints,
                color: AppColors.forest,
                strokeWidth: 2,
              ),
            ],
          ),
        ];
    }
  }

  Widget _buildLocationCard(
    AppLocalizations l10n,
    RecordDraft draft,
    LatLng? userLocation,
  ) {
    if (_usesPhotoLocations(draft)) {
      return _buildPhotoLocationCard(l10n, draft);
    }
    final point = draft.locationMode == LocationMode.polygon
        ? _centroid(draft.polygonPoints)
        : draft.pin;
    final String title;
    final String? subtitle;
    if (point == null) {
      title = l10n.recordNoLocationYet;
      subtitle = draft.locationMode == LocationMode.polygon
          ? l10n.recordPolygonHint
          : l10n.recordLocationUnavailable;
    } else if (draft.locationMode == LocationMode.polygon &&
        draft.polygonPoints.length < 3) {
      title = formatCoordinates(l10n, point.latitude, point.longitude);
      subtitle = l10n.recordPolygonNeedsMore(3 - draft.polygonPoints.length);
    } else {
      title = formatCoordinates(l10n, point.latitude, point.longitude);
      subtitle = draft.locationMode == LocationMode.circle
          ? l10n.locationRadius(draft.circleRadiusMeters.round())
          : null;
    }
    return LocationCard(
      title: title,
      subtitle: subtitle,
      recenterLabel: l10n.semanticsRecenter,
      onRecenter: _recenter,
    );
  }

  Widget _buildPhotoLocationCard(AppLocalizations l10n, RecordDraft draft) {
    final center = draft.locationCenter;
    final geometry = draft.locationGeometry;
    final points = draft.locationPoints;
    final title = center == null
        ? l10n.recordNoLocationYet
        : formatCoordinates(l10n, center.latitude, center.longitude);
    final String subtitle = switch (draft.locationMode) {
      LocationMode.pin =>
        points.isEmpty
            ? l10n.recordLocationUnavailable
            : l10n.recordPhotoPointCount(points.length),
      LocationMode.circle =>
        geometry is SpotCircle
            ? l10n.locationRadius(geometry.radiusMeters.round())
            : l10n.recordLocationUnavailable,
      LocationMode.polygon =>
        draft.locationGeometries.isEmpty
            ? l10n.recordPhotoPolygonHint
            : l10n.recordPhotoPointCount(points.length),
    };
    return LocationCard(
      title: title,
      subtitle: subtitle,
      recenterLabel: l10n.semanticsRecenter,
      onRecenter: _recenter,
    );
  }

  LatLng? _centroid(List<LatLng> points) {
    if (points.isEmpty) return null;
    var lat = 0.0;
    var lng = 0.0;
    for (final p in points) {
      lat += p.latitude;
      lng += p.longitude;
    }
    return LatLng(lat / points.length, lng / points.length);
  }
}

class _RemovableLocationPoint extends StatelessWidget {
  const _RemovableLocationPoint({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const ShroomPin(size: 34),
            Positioned(
              top: 0,
              right: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.forest, width: 1.5),
                ),
                child: const SizedBox(
                  width: 17,
                  height: 17,
                  child: Center(
                    child: ShroomIcon(
                      'close',
                      size: 11,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapFrame extends StatelessWidget {
  const _MapFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 360,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: AppColors.cardShadow,
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(19), child: child),
    );
  }
}

class _UndoPointButton extends StatelessWidget {
  const _UndoPointButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppColors.liftShadow,
        ),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: ShroomIcon('close', size: 18, color: AppColors.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
