import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../core/geometry/spot_geometry.dart';
import '../../core/theme/app_colors.dart';

const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _userAgent = 'shrooom/0.1 (https://git.greil.fr/mat/shrooom)';

class DraggableHandle {
  const DraggableHandle({required this.point, required this.onMoved});

  final LatLng point;
  final ValueChanged<LatLng> onMoved;
}

/// Élément de spot dessiné sur la carte (zone, cercle ou point isolé).
class SpotShape {
  const SpotShape({required this.geometry, this.color = AppColors.forest, this.label});

  final SpotGeometry geometry;
  final Color color;
  final String? label;
}

/// Carte de base de l'app : tuiles OSM chargées à la demande, marqueurs,
/// formes de spots, poignées déplaçables (pin, poignée de rayon, sommets).
///
/// Le drag des poignées désactive le pan de la carte pendant le geste :
/// `onPointerDown`/`onPointerUp` basculent `InteractiveFlag.drag`.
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
    if (_camera == null) return -1;
    for (var i = widget.handles.length - 1; i >= 0; i--) {
      final handle = widget.handles[i];
      final handlePixel = _camera!.latLngToScreenOffset(handle.point);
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
    final baseFlags = InteractiveFlag.drag |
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
        onMapEvent: (_) {
          final camera = MapCamera.maybeOf(context);
          if (camera != null) _camera = camera;
        },
      ),
      children: [
        TileLayer(urlTemplate: _tileUrl, userAgentPackageName: _userAgent),
        ...widget.extraLayers,
        if (widget.spotShapes.isNotEmpty) _shapesLayer(),
        if (widget.userLocation != null) _userLocationLayer(),
        MarkerLayer(markers: widget.markers),
        if (widget.handles.isNotEmpty) _handlesLayer(),
      ],
    );
  }

  Widget _shapesLayer() {
    final polygons = <Polygon>[];
    final circles = <CircleMarker>[];
    for (final shape in widget.spotShapes) {
      final g = shape.geometry;
      switch (g) {
        case SpotArea(:final points):
          polygons.add(Polygon(
            points: [for (final p in points) LatLng(p.latitude, p.longitude)],
            color: shape.color.withValues(alpha: 0.14),
            borderColor: shape.color,
            borderStrokeWidth: 2,
          ));
        case SpotCircle(:final center, :final radiusMeters):
          circles.add(CircleMarker(
            point: LatLng(center.latitude, center.longitude),
            radius: radiusMeters,
            useRadiusInMeter: true,
            color: shape.color.withValues(alpha: 0.14),
            borderStrokeWidth: 2,
            borderColor: shape.color,
          ));
        case SpotPoint(:final center):
          circles.add(CircleMarker(
            point: LatLng(center.latitude, center.longitude),
            radius: 6,
            color: shape.color,
            borderStrokeWidth: 2,
            borderColor: AppColors.surface,
          ));
      }
    }
    return Stack(
      children: [
        PolygonLayer(polygons: polygons),
        CircleLayer(circles: circles),
        if (widget.spotShapes.any((s) => s.label != null))
          MarkerLayer(
            markers: [
              for (final shape in widget.spotShapes)
                if (shape.label != null)
                  Marker(
                    point: _labelAnchor(shape.geometry),
                    width: 120,
                    height: 30,
                    alignment: Alignment.center,
                    child: _SpotLabel(shape.label!, shape.color),
                  ),
            ],
          ),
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
          child: const _UserDot(),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.forestLine),
        boxShadow: AppColors.cardShadow,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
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

/// Poignée déplaçable : cercle surface, contour forest épais.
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

/// Pin de localisation : goutte forest, contour surface, ombre au sol.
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
    final shadow = Paint()
      ..color = const Color(0xFF252E20).withValues(alpha: 0.16);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h - 3), width: w * 0.5, height: 6),
      shadow,
    );

    final path = Path();
    final head = Rect.fromCircle(center: Offset(w / 2, w / 2), radius: w / 2 - 2);
    path.addArc(head, 0, 3.14159);
    path.lineTo(w / 2, h - 2);
    path.close();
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
      Offset(w / 2, w / 2),
      w * 0.14,
      Paint()..color = AppColors.surface,
    );
  }

  @override
  bool shouldRepaint(_PinPainter oldDelegate) => oldDelegate.color != color;
}

LatLng toLatLng(GeoPoint p) => LatLng(p.latitude, p.longitude);
GeoPoint toGeoPoint(LatLng p) => GeoPoint(p.latitude, p.longitude);
