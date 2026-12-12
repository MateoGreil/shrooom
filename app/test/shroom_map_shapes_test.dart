import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/core/theme/app_colors.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/shroom_map.dart';

import 'support/widget_test_support.dart';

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
  HttpOverrides.global = NoNetworkHttpOverrides();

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

  test(
    'les points ne sont plus peints par le painter (marqueurs pin à la place)',
    () async {
      final bytes = await _paint([
        const SpotShape(geometry: SpotPoint(GeoPoint(48.4, 2.7))),
      ]);

      var painted = 0;
      for (var i = 3; i < bytes.lengthInBytes; i += 4) {
        if (bytes.getUint8(i) > 0) painted++;
      }
      expect(painted, 0);
    },
  );

  for (final (label, lines) in [('Cèpe', 1), ('Sous les chênes (Agaricus subrufescens)', 2)]) {
    testWidgets(
      'un spot réduit à un point montre un pin et son libellé ($lines ligne(s)) au-dessus',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('fr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ShroomMap(
                center: _center,
                zoom: 15,
                spotShapes: [
                  SpotShape(
                    spotId: 'spot',
                    label: label,
                    labelAnchor: GeoPoint(48.4, 2.7),
                    geometry: const SpotPoint(GeoPoint(48.4, 2.7)),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final layers = tester.widgetList<MarkerLayer>(find.byType(MarkerLayer));
        final pointMarkers = [
          for (final layer in layers)
            for (final marker in layer.markers)
              if (marker.child is Column) marker,
        ];
        expect(pointMarkers, hasLength(1));
        expect(pointMarkers.single.alignment, Alignment.topCenter);
        final labelText = find.text(label);
        final labelRect = tester.getRect(labelText);
        expect(
          tester.widget<Text>(labelText).maxLines,
          2,
          reason: 'un nom long passe sur deux lignes plutôt que de déborder',
        );
        expect(
          pointMarkers.single.height,
          closeTo(tester.getRect(find.ancestor(of: labelText, matching: find.byType(Column)).first).height, 0.5),
          reason: 'le marqueur fait exactement la hauteur du libellé et du pin',
        );
        expect(
          labelRect.width + 22,
          lessThanOrEqualTo(220),
          reason: 'le libellé reste dans la largeur maximale du marqueur',
        );
        expect(find.byType(ShroomPin), findsOneWidget);

        final pinRect = tester.getRect(find.byType(ShroomPin));
        expect(
          labelRect.bottom,
          lessThanOrEqualTo(pinRect.top),
          reason: 'le libellé ne recouvre pas le pin',
        );
        final realCamera = MapCamera.of(
          tester.element(find.byType(TileLayer)),
        );
        final anchorY = realCamera.latLngToScreenOffset(_center).dy;
        expect(
          pinRect.bottom,
          closeTo(anchorY, 2),
          reason: 'la pointe du pin tombe sur la coordonnée',
        );
      },
    );
  }
}
