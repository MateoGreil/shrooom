import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import 'marker_layout.dart';

const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _userAgentPackageName = 'fr.greil.shrooom';
const _labelMaxWidth = 220.0;
const _labelGap = 6.0;
const _pinSize = 30.0;
const _labelBorderWidth = 1.0;
const _badgeSize = 36.0;
const _maxZoom = 19.0;
const _groupFitPadding = EdgeInsets.all(80);

const _labelTextStyle = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800);

const _labelPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 4);

Size _labelSize(String text, TextStyle style, TextScaler textScaler) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 2,
    ellipsis: '…',
    textScaler: textScaler,
  );
  painter.layout(
    maxWidth: _labelMaxWidth - _labelPadding.horizontal - 2 * _labelBorderWidth,
  );
  final size = painter.size;
  painter.dispose();
  return Size(
    size.width + _labelPadding.horizontal + 2 * _labelBorderWidth,
    size.height + _labelPadding.vertical + 2 * _labelBorderWidth,
  );
}

class DraggableHandle {
  const DraggableHandle({required this.point, required this.onMoved});

  final LatLng point;
  final ValueChanged<LatLng> onMoved;
}

class SpotShape {
  const SpotShape({
    required this.geometry,
    this.color = AppColors.forest,
    this.label,
    this.title,
    this.spotId,
    this.labelAnchor,
    this.onTap,
  });

  final SpotGeometry geometry;
  final Color color;
  final String? label;
  final String? title;
  final String? spotId;
  final GeoPoint? labelAnchor;
  final VoidCallback? onTap;
}

class ShroomMap extends StatefulWidget {
  const ShroomMap({
    super.key,
    this.controller,
    required this.center,
    required this.zoom,
    this.spotShapes = const [],
    this.markers = const [],
    this.handles = const [],
    this.extraLayers = const [],
    this.onTap,
    this.onLongPress,
    this.onOpenGroup,
    this.userLocation,
    this.interactive = true,
    this.initialCameraFit,
  });

  final MapController? controller;
  final LatLng center;
  final double zoom;
  final List<SpotShape> spotShapes;
  final List<Marker> markers;
  final List<DraggableHandle> handles;
  final List<Widget> extraLayers;
  final void Function(LatLng)? onTap;
  final void Function(LatLng)? onLongPress;
  final ValueChanged<List<SpotShape>>? onOpenGroup;
  final LatLng? userLocation;
  final bool interactive;
  final CameraFit? initialCameraFit;

  @override
  State<ShroomMap> createState() => _ShroomMapState();
}

class _ShroomMapState extends State<ShroomMap> {
  MapController? _ownController;
  MapCamera? _camera;
  int _draggingHandle = -1;

  MapController get _controller =>
      widget.controller ?? (_ownController ??= MapController());

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  int _handleAt(Offset localPosition) {
    final camera = _camera ?? _controller.camera;
    for (var i = widget.handles.length - 1; i >= 0; i--) {
      final handle = widget.handles[i];
      final handlePixel = camera.latLngToScreenOffset(handle.point);
      final distance = (handlePixel - localPosition).distance;
      if (distance <= 28) return i;
    }
    return -1;
  }

  void _onPointerDown(PointerDownEvent event, LatLng latLng) {
    final index = _handleAt(event.localPosition);
    if (index < 0) return;
    setState(() => _draggingHandle = index);
  }

  void _onPointerMove(PointerMoveEvent event, LatLng latLng) {
    if (_draggingHandle < 0 || _draggingHandle >= widget.handles.length) return;
    widget.handles[_draggingHandle].onMoved(latLng);
  }

  void _onPointerUp(PointerUpEvent event, LatLng latLng) {
    if (_draggingHandle < 0) return;
    widget.handles[_draggingHandle].onMoved(latLng);
    setState(() => _draggingHandle = -1);
  }

  @override
  Widget build(BuildContext context) {
    final dragging = _draggingHandle >= 0;
    final baseFlags =
        InteractiveFlag.drag |
        InteractiveFlag.pinchZoom |
        InteractiveFlag.doubleTapZoom |
        InteractiveFlag.doubleTapDragZoom |
        InteractiveFlag.scrollWheelZoom |
        InteractiveFlag.flingAnimation;
    final flags = !widget.interactive
        ? InteractiveFlag.none
        : dragging
        ? InteractiveFlag.none
        : baseFlags;

    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: widget.center,
        initialZoom: widget.zoom,
        initialCameraFit: widget.initialCameraFit,
        minZoom: 3,
        maxZoom: _maxZoom,
        interactionOptions: InteractionOptions(flags: flags),
        backgroundColor: AppColors.bg,
        onTap: (_, latLng) => widget.onTap?.call(latLng),
        onLongPress: (_, latLng) => widget.onLongPress?.call(latLng),
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: (_, _) {
          if (_draggingHandle >= 0) setState(() => _draggingHandle = -1);
        },
        onMapEvent: (event) => _camera = event.camera,
      ),
      children: [
        TileLayer(
          urlTemplate: _tileUrl,
          userAgentPackageName: _userAgentPackageName,
        ),
        ...widget.extraLayers,
        if (widget.userLocation != null) _userLocationLayer(),
        if (widget.spotShapes.isNotEmpty) _shapesLayer(),
        MarkerLayer(markers: widget.markers),
        if (widget.handles.isNotEmpty) _handlesLayer(),
        Positioned(
          left: 4,
          bottom: 4,
          child: _TileAttribution(AppLocalizations.of(context).mapAttribution),
        ),
      ],
    );
  }

  Widget _shapesLayer() {
    return Stack(
      children: [
        _SpotShapesLayer(
          shapes: [
            for (final shape in widget.spotShapes)
              if (shape.geometry is! SpotPoint) shape,
          ],
        ),
        _SpotMarkersLayer(
          shapes: widget.spotShapes,
          controller: _controller,
          onOpenGroup: widget.onOpenGroup,
        ),
      ],
    );
  }

  Widget _userLocationLayer() {
    final here = widget.userLocation!;
    return MarkerLayer(
      markers: [
        Marker(
          point: here,
          width: 28,
          height: 28,
          child: const IgnorePointer(child: _UserDot()),
        ),
      ],
    );
  }

  Widget _handlesLayer() {
    return MarkerLayer(
      markers: [
        for (final h in widget.handles)
          Marker(
            point: h.point,
            width: 48,
            height: 48,
            child: const _HandleDot(),
          ),
      ],
    );
  }
}

class _MapSpot {
  _MapSpot(this.shapes);

  final List<SpotShape> shapes;

  SpotShape get main => shapes.first;

  late final List<LatLng> outline = [
    for (final shape in shapes)
      for (final point in geometryOutline(shape.geometry)) toLatLng(point),
  ];

  late final LatLng center = toLatLng(
    main.labelAnchor ??
        boundingBoxCenter([for (final shape in shapes) shape.geometry]),
  );

  late final List<SpotShape> uncoveredPoints = [
    for (final shape in shapes)
      if (shape.geometry case SpotPoint(:final center))
        if (!shapes.any(
          (other) =>
              other.geometry is! SpotPoint &&
              geometryContains(other.geometry, center),
        ))
          shape,
  ];

  static List<_MapSpot> group(List<SpotShape> shapes) {
    final bySpot = <Object, List<SpotShape>>{};
    for (final shape in shapes) {
      bySpot.putIfAbsent(shape.spotId ?? shape, () => []).add(shape);
    }
    return [for (final parts in bySpot.values) _MapSpot(parts)];
  }
}

class _SpotPin {
  const _SpotPin({
    required this.spot,
    required this.shape,
    required this.point,
  });

  final _MapSpot spot;
  final SpotShape shape;
  final LatLng point;
}

class _SpotMarkersLayer extends StatefulWidget {
  const _SpotMarkersLayer({
    required this.shapes,
    required this.controller,
    required this.onOpenGroup,
  });

  final List<SpotShape> shapes;
  final MapController controller;
  final ValueChanged<List<SpotShape>>? onOpenGroup;

  @override
  State<_SpotMarkersLayer> createState() => _SpotMarkersLayerState();
}

class _SpotMarkersLayerState extends State<_SpotMarkersLayer> {
  final Map<String, Size> _labelSizes = {};
  late List<_MapSpot> _spots = _MapSpot.group(widget.shapes);
  List<Marker> _markers = const [];
  double? _layoutZoom;
  TextStyle? _labelStyle;
  TextScaler _textScaler = TextScaler.noScaling;

  bool get _groupingEnabled => widget.onOpenGroup != null;

  @override
  void didUpdateWidget(_SpotMarkersLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _spots = _MapSpot.group(widget.shapes);
    _layoutZoom = null;
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final labelStyle = DefaultTextStyle.of(context).style
        .merge(_labelTextStyle);
    final textScaler = MediaQuery.textScalerOf(context);
    if (labelStyle != _labelStyle || textScaler != _textScaler) {
      _labelStyle = labelStyle;
      _textScaler = textScaler;
      _labelSizes.clear();
      _layoutZoom = null;
    }
    if (camera.zoom != _layoutZoom) {
      _layoutZoom = camera.zoom;
      _markers = _layout(camera);
    }
    return MarkerLayer(markers: _markers);
  }

  Size _sizeOf(String label) => _labelSizes.putIfAbsent(
    label,
    () => _labelSize(label, _labelStyle!, _textScaler),
  );

  bool _shownAsPin(_MapSpot spot, MapCamera camera, double zoom) {
    if (!_groupingEnabled) return false;
    final first = camera.projectAtZoom(spot.outline.first, zoom);
    var bounds = first & Size.zero;
    for (final point in spot.outline.skip(1)) {
      bounds = bounds.expandToInclude(
        camera.projectAtZoom(point, zoom) & Size.zero,
      );
    }
    return bounds.longestSide < _pinSize;
  }

  List<_SpotPin> _pinsOf(_MapSpot spot, MapCamera camera, double zoom) {
    if (_shownAsPin(spot, camera, zoom)) {
      return [_SpotPin(spot: spot, shape: spot.main, point: spot.center)];
    }
    return [
      for (final shape in spot.uncoveredPoints)
        _SpotPin(
          spot: spot,
          shape: shape,
          point: toLatLng(
            (shape.label == null ? null : shape.labelAnchor) ??
                geometryCenter(shape.geometry)!,
          ),
        ),
    ];
  }

  List<List<_SpotPin>> _groupPins(
    List<_SpotPin> pins,
    MapCamera camera,
    double zoom,
  ) => [
    for (final cluster in clusterPoints([
      for (final pin in pins) camera.projectAtZoom(pin.point, zoom),
    ], _groupingEnabled ? _badgeSize : 0))
      [for (final index in cluster.members) pins[index]],
  ];

  List<Marker> _layout(MapCamera camera) {
    final zoom = camera.zoom;
    final pins = <_SpotPin>[];
    final zoneLabels = <SpotShape, LatLng>{};
    for (final spot in _spots) {
      final spotPins = _pinsOf(spot, camera, zoom);
      pins.addAll(spotPins);
      if (spot.main.label != null &&
          !spotPins.any((pin) => identical(pin.shape, spot.main))) {
        zoneLabels[spot.main] = spot.center;
      }
    }

    final badges = <Marker>[];
    final singlePins = <_SpotPin>[];
    final obstacles = <Rect>[];
    for (final group in _groupPins(pins, camera, zoom)) {
      final spots = {for (final pin in group) pin.spot}.toList();
      if (spots.length == 1) {
        final pin = group.firstWhere(
          (pin) => pin.shape.label != null,
          orElse: () => group.first,
        );
        singlePins.add(pin);
        obstacles.add(_rectAbove(camera.projectAtZoom(pin.point), _pinSize));
        continue;
      }
      final center =
          group
              .map((pin) => camera.projectAtZoom(pin.point))
              .reduce((a, b) => a + b) /
          group.length.toDouble();
      obstacles.add(_rectAbove(center, _badgeSize));
      badges.add(
        Marker(
          point: camera.unprojectAtZoom(center),
          width: _badgeSize,
          height: _badgeSize,
          alignment: Alignment.topCenter,
          child: SpotGroupBadge(
            count: spots.length,
            onTap: () => _openGroup(spots),
          ),
        ),
      );
    }

    final labelledPins = [
      for (final pin in singlePins)
        if (pin.shape.label != null) pin,
    ];
    final placedLabels = placeLabels(
      obstacles: obstacles,
      candidates: [
        for (final pin in labelledPins)
          [
            _pinLabelRect(
              camera.projectAtZoom(pin.point),
              _sizeOf(pin.shape.label!),
            ),
          ],
        for (final MapEntry(key: shape, value: center) in zoneLabels.entries)
          _zoneLabelRects(camera.projectAtZoom(center), _sizeOf(shape.label!)),
      ],
    );
    final namedPins = {
      for (var i = 0; i < labelledPins.length; i++)
        if (placedLabels[i] != null) labelledPins[i],
    };
    final zoneShapes = zoneLabels.keys.toList();

    return [
      for (var i = 0; i < zoneShapes.length; i++)
        if (placedLabels[labelledPins.length + i] case final rect?)
          _zoneLabelMarker(zoneShapes[i], rect, camera),
      for (final pin in singlePins)
        namedPins.contains(pin) ? _namedPinMarker(pin) : _pinMarker(pin),
      ...badges,
    ];
  }

  Rect _rectAbove(Offset anchor, double size) =>
      Rect.fromLTWH(anchor.dx - size / 2, anchor.dy - size, size, size);

  Rect _pinLabelRect(Offset anchor, Size size) => Rect.fromLTWH(
    anchor.dx - size.width / 2,
    anchor.dy - _pinSize - _labelGap - size.height,
    size.width,
    size.height,
  );

  List<Rect> _zoneLabelRects(Offset center, Size size) {
    final step = Offset(0, size.height + _labelGap);
    return [
      for (final offset in [Offset.zero, -step, step])
        Rect.fromCenter(
          center: center + offset,
          width: size.width,
          height: size.height,
        ),
    ];
  }

  Marker _zoneLabelMarker(SpotShape shape, Rect rect, MapCamera camera) =>
      Marker(
        point: camera.unprojectAtZoom(rect.center),
        width: _labelMaxWidth,
        height: rect.height,
        child: Center(
          child: GestureDetector(
            onTap: shape.onTap,
            child: _SpotLabel(shape.label!, shape.color),
          ),
        ),
      );

  Marker _pinMarker(_SpotPin pin) => Marker(
    point: pin.point,
    width: _pinSize,
    height: _pinSize,
    alignment: Alignment.topCenter,
    child: GestureDetector(
      onTap: pin.shape.onTap,
      child: ShroomPin(color: pin.shape.color, size: _pinSize),
    ),
  );

  Marker _namedPinMarker(_SpotPin pin) => Marker(
    point: pin.point,
    width: _labelMaxWidth,
    height: _sizeOf(pin.shape.label!).height + _labelGap + _pinSize,
    alignment: Alignment.topCenter,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        GestureDetector(
          onTap: pin.shape.onTap,
          child: _SpotLabel(pin.shape.label!, pin.shape.color),
        ),
        const SizedBox(height: _labelGap),
        GestureDetector(
          onTap: pin.shape.onTap,
          child: ShroomPin(color: pin.shape.color, size: _pinSize),
        ),
      ],
    ),
  );

  bool _separableByZooming(List<_MapSpot> spots, MapCamera camera) {
    if (camera.zoom >= _maxZoom) return false;
    final pins = [for (final spot in spots) ..._pinsOf(spot, camera, _maxZoom)];
    final groups = _groupPins(pins, camera, _maxZoom);
    return !groups.any(
      (group) => {for (final pin in group) pin.spot}.length == spots.length,
    );
  }

  void _openGroup(List<_MapSpot> spots) {
    final camera = widget.controller.camera;
    if (!_separableByZooming(spots, camera)) {
      widget.onOpenGroup?.call([for (final spot in spots) spot.main]);
      return;
    }
    final fitted = CameraFit.coordinates(
      coordinates: [for (final spot in spots) ...spot.outline],
      padding: _groupFitPadding,
      maxZoom: _maxZoom,
    ).fit(camera);
    widget.controller.move(
      fitted.center,
      math.max(fitted.zoom, math.min(camera.zoom + 1, _maxZoom)),
    );
  }
}

class SpotGroupBadge extends StatelessWidget {
  const SpotGroupBadge({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).semanticsMapGroup(count),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.forest,
            border: Border.all(color: AppColors.surface, width: 2.5),
            boxShadow: AppColors.segmentShadow,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$count',
              style: _labelTextStyle.copyWith(color: AppColors.onForest),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotLabel extends StatelessWidget {
  const _SpotLabel(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: _labelMaxWidth),
      padding: _labelPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.forestLine),
        boxShadow: AppColors.cardShadow,
      ),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: _labelTextStyle.copyWith(color: color),
      ),
    );
  }
}

class _UserDot extends StatelessWidget {
  const _UserDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.forest.withValues(alpha: 0.18),
      ),
      child: Center(
        child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.forest,
            border: Border.all(color: AppColors.surface, width: 2),
          ),
        ),
      ),
    );
  }
}

class _HandleDot extends StatelessWidget {
  const _HandleDot();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
          border: Border.all(color: AppColors.forest, width: 2.4),
        ),
      ),
    );
  }
}

class ShroomPin extends StatelessWidget {
  const ShroomPin({super.key, this.color = AppColors.forest, this.size = 40});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PinPainter(color)),
    );
  }
}

class _PinPainter extends CustomPainter {
  const _PinPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shadow = Paint()..color = AppColors.ink.withValues(alpha: 0.16);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h - 3), width: w * 0.5, height: 6),
      shadow,
    );

    final radius = w * 0.34;
    final headCenter = Offset(w / 2, radius + 2.5);
    final tip = Offset(w / 2, h - 5);
    final tangent = math.acos(radius / (tip.dy - headCenter.dy));
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..arcTo(
        Rect.fromCircle(center: headCenter, radius: radius),
        math.pi / 2 + tangent,
        2 * math.pi - 2 * tangent,
        false,
      )
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawCircle(
      headCenter,
      radius * 0.38,
      Paint()..color = AppColors.surface,
    );
  }

  @override
  bool shouldRepaint(_PinPainter oldDelegate) => oldDelegate.color != color;
}

LatLng toLatLng(GeoPoint p) => LatLng(p.latitude, p.longitude);
GeoPoint toGeoPoint(LatLng p) => GeoPoint(p.latitude, p.longitude);

class _TileAttribution extends StatelessWidget {
  const _TileAttribution(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bg.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.ink),
        ),
      ),
    );
  }
}

class _SpotShapesLayer extends StatelessWidget {
  const _SpotShapesLayer({required this.shapes});

  final List<SpotShape> shapes;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    return MobileLayerTransformer(
      child: CustomPaint(
        painter: SpotShapesPainter(shapes: shapes, camera: camera),
        size: camera.size,
      ),
    );
  }
}

class SpotShapesPainter extends CustomPainter {
  const SpotShapesPainter({required this.shapes, required this.camera});

  final List<SpotShape> shapes;
  final MapCamera camera;

  static const _fillAlpha = 0.14;
  static const _borderWidth = 2.0;
  static const _distance = Distance();

  @override
  void paint(Canvas canvas, Size size) {
    final groups = <(Object, Color), List<SpotGeometry>>{};
    for (var i = 0; i < shapes.length; i++) {
      final shape = shapes[i];
      groups
          .putIfAbsent((shape.spotId ?? i, shape.color), () => [])
          .add(shape.geometry);
    }
    for (final entry in groups.entries) {
      _paintGroup(canvas, size, color: entry.key.$2, parts: entry.value);
    }
  }

  void _paintGroup(
    Canvas canvas,
    Size size, {
    required Color color,
    required List<SpotGeometry> parts,
  }) {
    final zones = <Path>[];
    final inners = <Path>[];
    final freePoints = <Offset>[];
    for (final part in parts) {
      switch (part) {
        case SpotArea(:final points) when points.length >= 3:
          zones.add(_areaPath(points));
          inners.add(_shrunkAreaPath(points));
        case SpotCircle(:final center, :final radiusMeters):
          zones.add(_zonePath(center, radiusMeters));
          inners.add(_zonePath(center, radiusMeters, inset: _borderWidth));
        case SpotPoint(:final center):
          freePoints.add(_offset(center));
        case SpotArea():
          break;
      }
    }
    if (zones.isEmpty) return;
    final bounds = zones
        .map((path) => path.getBounds())
        .reduce((a, b) => a.expandToInclude(b));
    final worldWidth = camera.getWorldWidthAtZoom();
    final firstCopy = (-bounds.right / worldWidth).ceil();
    final lastCopy = ((size.width - bounds.left) / worldWidth).floor();
    if (firstCopy > lastCopy) return;

    for (var copy = firstCopy; copy <= lastCopy; copy++) {
      final shift = Offset(worldWidth * copy, 0);
      final shifted = [for (final zone in zones) zone.shift(shift)];
      _paintZone(canvas, shifted, [
        for (final inner in inners) inner.shift(shift),
      ], color: color);
    }
  }

  void _paintZone(
    Canvas canvas,
    List<Path> zones,
    List<Path> inners, {
    required Color color,
  }) {
    final bounds = zones
        .map((path) => path.getBounds())
        .reduce((a, b) => a.expandToInclude(b))
        .inflate(_borderWidth);
    final white = Paint()..color = AppColors.surface;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _borderWidth * 2
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.surface;
    final erase = Paint()..blendMode = BlendMode.dstOut;
    final tint = Paint()..blendMode = BlendMode.srcIn;

    canvas.saveLayer(bounds, Paint());
    for (final zone in zones) {
      canvas.drawPath(zone, white);
    }
    canvas.drawRect(bounds, tint..color = color.withValues(alpha: _fillAlpha));
    canvas.restore();

    canvas.saveLayer(bounds, Paint());
    for (final zone in zones) {
      canvas.drawPath(zone, stroke);
    }
    for (final inner in inners) {
      canvas.drawPath(inner, erase);
    }
    canvas.drawRect(bounds, tint..color = color);
    canvas.restore();
  }

  Offset _offset(GeoPoint point) =>
      camera.getOffsetFromOrigin(LatLng(point.latitude, point.longitude));

  Path _areaPath(List<GeoPoint> vertices) {
    final path = Path();
    final first = _offset(vertices.first);
    path.moveTo(first.dx, first.dy);
    for (final vertex in vertices.skip(1)) {
      final offset = _offset(vertex);
      path.lineTo(offset.dx, offset.dy);
    }
    return path..close();
  }

  Path _zonePath(GeoPoint center, double radiusMeters, {double inset = 0}) {
    final origin = _offset(center);
    final south = camera.getOffsetFromOrigin(
      _distance.offset(
        LatLng(center.latitude, center.longitude),
        radiusMeters,
        180,
      ),
    );
    return Path()..addOval(
      Rect.fromCircle(
        center: origin,
        radius: math.max(0, (origin - south).distance - inset),
      ),
    );
  }

  Path _shrunkAreaPath(List<GeoPoint> vertices) {
    final points = [for (final vertex in vertices) _offset(vertex)];
    final centroid = points
        .reduce((a, b) => a + b)
        .scale(1 / points.length, 1 / points.length);
    var nearest = double.infinity;
    for (final point in points) {
      nearest = math.min(nearest, (point - centroid).distance);
    }
    final factor = ((nearest - _borderWidth) / nearest).clamp(0.0, 1.0);
    final path = Path();
    final first = centroid + (points.first - centroid) * factor;
    path.moveTo(first.dx, first.dy);
    for (final point in points.skip(1)) {
      final moved = centroid + (point - centroid) * factor;
      path.lineTo(moved.dx, moved.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(SpotShapesPainter oldDelegate) =>
      oldDelegate.camera != camera || !identical(oldDelegate.shapes, shapes);
}
