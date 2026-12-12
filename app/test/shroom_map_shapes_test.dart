import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/core/theme/app_colors.dart';
import 'package:shrooom/shared/widgets/shroom_map.dart';

const _size = Size(400, 400);
const _center = LatLng(48.4, 2.7);
const _distance = Distance();

MapCamera _camera() => MapCamera(
  crs: const Epsg3857(),
  center: _center,
  zoom: 15,
  rotation: 0,
  nonRotatedSize: _size,
);

Offset _screen(LatLng point) => _camera().getOffsetFromOrigin(point);

GeoPoint _geo(LatLng point) => GeoPoint(point.latitude, point.longitude);

List<GeoPoint> _polygonAroundCircle() {
  final west = _distance.offset(_center, 350, 270);
  final east = _distance.offset(_center, 500, 90);
  final north = _distance.offset(_center, 250, 0).latitude;
  final south = _distance.offset(_center, 250, 180).latitude;
  return [
    GeoPoint(north, west.longitude),
    GeoPoint(north, east.longitude),
    GeoPoint(south, east.longitude),
    GeoPoint(south, west.longitude),
  ];
}

Future<ByteData> _paint(List<SpotShape> shapes) async {
  final recorder = ui.PictureRecorder();
  SpotShapesPainter(
    shapes: shapes,
    camera: _camera(),
  ).paint(Canvas(recorder), _size);
  final image = await recorder.endRecording().toImage(
    _size.width.toInt(),
    _size.height.toInt(),
  );
  final bytes = (await image.toByteData())!;
  image.dispose();
  return bytes;
}

int _maxAlpha(ByteData bytes, Offset at, {int radius = 2}) {
  var max = 0;
  for (var dy = -radius; dy <= radius; dy++) {
    for (var dx = -radius; dx <= radius; dx++) {
      final x = at.dx.round() + dx;
      final y = at.dy.round() + dy;
      final alpha = bytes.getUint8((y * _size.width.toInt() + x) * 4 + 3);
      if (alpha > max) max = alpha;
    }
  }
  return max;
}

const _singleFillAlpha = 36;

void main() {
  test(
    'les parties d\'un même spot se dessinent comme une seule forme',
    () async {
      final bytes = await _paint([
        SpotShape(
          spotId: 'spot',
          color: AppColors.forest,
          geometry: SpotCircle(_geo(_center), 300),
        ),
        SpotShape(
          spotId: 'spot',
          color: AppColors.forest,
          geometry: SpotArea(_polygonAroundCircle()),
        ),
      ]);

      expect(
        _maxAlpha(bytes, _screen(_center)),
        closeTo(_singleFillAlpha, 2),
        reason: 'le chevauchement ne cumule pas la transparence',
      );
      expect(
        _maxAlpha(bytes, _screen(_distance.offset(_center, 300, 270))),
        lessThan(50),
        reason: 'aucun contour de cercle à l\'intérieur de la zone',
      );
      expect(
        _maxAlpha(bytes, _screen(_distance.offset(_center, 500, 90))),
        greaterThan(200),
        reason: 'le bord extérieur de la zone garde son contour',
      );
      expect(
        _maxAlpha(
          bytes,
          _screen(
            LatLng(
              _distance.offset(_center, 250, 0).latitude,
              _distance.offset(_center, 450, 90).longitude,
            ),
          ),
        ),
        greaterThan(200),
        reason: 'le bord extérieur de la zone garde son contour',
      );
    },
  );

  test(
    'deux spots distincts qui se chevauchent restent dessinés séparément',
    () async {
      final bytes = await _paint([
        SpotShape(
          spotId: 'a',
          color: AppColors.forest,
          geometry: SpotCircle(_geo(_center), 300),
        ),
        SpotShape(
          spotId: 'b',
          color: AppColors.forest,
          geometry: SpotArea(_polygonAroundCircle()),
        ),
      ]);

      expect(_maxAlpha(bytes, _screen(_center)), greaterThan(55));
      expect(
        _maxAlpha(bytes, _screen(_distance.offset(_center, 300, 270))),
        greaterThan(200),
      );
    },
  );

  test(
    'un point couvert par une zone du même spot ne trace pas de contour',
    () async {
      final covered = _distance.offset(_center, 100, 90);
      final bytes = await _paint([
        SpotShape(spotId: 'spot', geometry: SpotCircle(_geo(_center), 300)),
        SpotShape(spotId: 'spot', geometry: SpotPoint(_geo(covered))),
      ]);

      expect(_maxAlpha(bytes, _screen(covered)), lessThan(50));
    },
  );

  test('un point isolé reste un disque plein', () async {
    final bytes = await _paint([
      const SpotShape(geometry: SpotPoint(GeoPoint(48.4, 2.7))),
    ]);

    final center = _screen(_center);
    final index =
        (center.dy.round() * _size.width.toInt() + center.dx.round()) * 4;
    final forest = AppColors.forest.toARGB32();
    expect(bytes.getUint8(index + 3), 255);
    expect(bytes.getUint8(index), (forest >> 16) & 0xFF);
    expect(bytes.getUint8(index + 1), (forest >> 8) & 0xFF);
    expect(bytes.getUint8(index + 2), forest & 0xFF);
  });
}
