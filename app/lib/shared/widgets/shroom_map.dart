import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';

const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _userAgentPackageName = 'fr.greil.shrooom';
const _labelMaxWidth = 220.0;
const _labelGap = 6.0;
const _pinSize = 30.0;
const _labelBorderWidth = 1.0;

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
    this.spotId,
    this.labelAnchor,
    this.onTap,
  });

  final SpotGeometry geometry;
  final Color color;
  final String? label;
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
    this.userLocation,
    this.interactive = true,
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
  final LatLng? userLocation;
  final bool interactive;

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
        minZoom: 3,
        maxZoom: 19,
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
        if (widget.spotShapes.isNotEmpty) _shapesLayer(),
        if (widget.userLocation != null) _userLocationLayer(),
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
    final zonesBySpot = <String?>{};
    for (final shape in widget.spotShapes) {
      if (shape.geometry is! SpotPoint) zonesBySpot.add(shape.spotId);
    }
    final pointPins = <SpotShape>[];
    for (final shape in widget.spotShapes) {
      if (shape.geometry is! SpotPoint) continue;
      final point = (shape.geometry as SpotPoint).center;
      final covered = widget.spotShapes.any(
        (other) =>
            other.spotId == shape.spotId &&
            other.geometry is! SpotPoint &&
            geometryContains(other.geometry, point),
      );
      if (!covered) pointPins.add(shape);
    }

    final markers = <Marker>[];
    final baseStyle = DefaultTextStyle.of(context).style;
    final textScaler = MediaQuery.textScalerOf(context);
    for (final shape in widget.spotShapes) {
      final isPoint = shape.geometry is SpotPoint;
      final isPin = isPoint && pointPins.contains(shape);
      if (isPin && shape.label != null) {
        final labelSize = _labelSize(
          shape.label!,
          baseStyle.merge(_labelTextStyle),
          textScaler,
        );
        markers.add(
          Marker(
            point: shape.labelAnchor != null
                ? toLatLng(shape.labelAnchor!)
                : _labelAnchor(shape.geometry),
            width: _labelMaxWidth,
            height: labelSize.height + _labelGap + _pinSize,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: shape.onTap,
                  child: _SpotLabel(shape.label!, shape.color),
                ),
                const SizedBox(height: _labelGap),
                GestureDetector(
                  onTap: shape.onTap,
                  child: ShroomPin(color: shape.color, size: _pinSize),
                ),
              ],
            ),
          ),
        );
      } else if (isPin) {
        markers.add(
          Marker(
            point: _labelAnchor(shape.geometry),
            width: _pinSize,
            height: _pinSize,
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: shape.onTap,
              child: ShroomPin(color: shape.color, size: _pinSize),
            ),
          ),
        );
      } else if (shape.label != null) {
        final labelSize = _labelSize(
          shape.label!,
          baseStyle.merge(_labelTextStyle),
          textScaler,
        );
        markers.add(
          Marker(
            point: shape.labelAnchor != null
                ? toLatLng(shape.labelAnchor!)
                : _labelAnchor(shape.geometry),
            width: _labelMaxWidth,
            height: labelSize.height,
            alignment: Alignment.center,
            child: Center(
              child: GestureDetector(
                onTap: shape.onTap,
                child: _SpotLabel(shape.label!, shape.color),
              ),
            ),
          ),
        );
      }
    }

    return Stack(
      children: [
        _SpotShapesLayer(
          shapes: [
            for (final shape in widget.spotShapes)
              if (shape.geometry is! SpotPoint) shape,
          ],
        ),
        if (markers.isNotEmpty) MarkerLayer(markers: markers),
      ],
    );
  }

  LatLng _labelAnchor(SpotGeometry geometry) {
    switch (geometry) {
      case SpotPoint(:final center):
        return LatLng(center.latitude, center.longitude);
      case SpotCircle(:final center):
        return LatLng(center.latitude, center.longitude);
      case SpotArea(:final points):
        var lat = 0.0, lng = 0.0;
        for (final p in points) {
          lat += p.latitude;
          lng += p.longitude;
        }
        return LatLng(lat / points.length, lng / points.length);
    }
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
