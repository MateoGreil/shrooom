import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/l10n/app_localizations.dart';
import 'package:shrooom/shared/widgets/shroom_map.dart';

import 'support/widget_test_support.dart';

const _center = LatLng(48.4, 2.7);
const _distance = Distance();

SpotShape _point(String name, {double east = 0}) {
  final position = _distance.offset(_center, east, 90);
  return SpotShape(
    spotId: name,
    label: name,
    title: name,
    geometry: SpotPoint(toGeoPoint(position)),
  );
}

Future<MapController> _pumpMap(
  WidgetTester tester, {
  required List<SpotShape> shapes,
  required double zoom,
  ValueChanged<List<SpotShape>>? onOpenGroup,
}) async {
  final controller = MapController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ShroomMap(
          controller: controller,
          center: _center,
          zoom: zoom,
          spotShapes: shapes,
          onOpenGroup: onOpenGroup,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  HttpOverrides.global = NoNetworkHttpOverrides();

  testWidgets('la pastille regroupe les spots proches et zoome dessus', (
    tester,
  ) async {
    final opened = <List<SpotShape>>[];
    final controller = await _pumpMap(
      tester,
      zoom: 11,
      shapes: [
        _point('Cèpe'),
        _point('Girolle', east: 300),
        _point('Morille', east: 600),
      ],
      onOpenGroup: opened.add,
    );

    expect(find.byType(ShroomPin), findsNothing);
    expect(find.text('Cèpe'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(SpotGroupBadge),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(SpotGroupBadge));
    await tester.pumpAndSettle();

    expect(controller.camera.zoom, greaterThan(11));
    expect(opened, isEmpty);
    expect(find.byType(SpotGroupBadge), findsNothing);
    expect(find.byType(ShroomPin), findsNWidgets(3));
    for (final name in ['Cèpe', 'Girolle', 'Morille']) {
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('des spots inséparables au zoom maximal ouvrent la liste', (
    tester,
  ) async {
    final opened = <List<SpotShape>>[];
    final controller = await _pumpMap(
      tester,
      zoom: 15,
      shapes: [_point('Cèpe'), _point('Girolle', east: 1)],
      onOpenGroup: opened.add,
    );

    await tester.tap(find.byType(SpotGroupBadge));
    await tester.pumpAndSettle();

    expect(controller.camera.zoom, 15);
    expect(
      [for (final shape in opened.single) shape.title],
      ['Cèpe', 'Girolle'],
    );
  });

  testWidgets('un nom qui en chevauche un autre attend un zoom plus fort', (
    tester,
  ) async {
    const first = 'Entolome en bouclier';
    const second = 'Cèpe bronzé';
    final controller = await _pumpMap(
      tester,
      zoom: 14,
      shapes: [_point(first), _point(second, east: 400)],
      onOpenGroup: (_) {},
    );

    expect(find.byType(ShroomPin), findsNWidgets(2));
    expect(find.text(first), findsOneWidget);
    expect(find.text(second), findsNothing);

    controller.move(_center, 16);
    await tester.pumpAndSettle();
    expect(find.text(first), findsOneWidget);
    expect(find.text(second), findsOneWidget);
  });

  testWidgets('une zone trop petite pour être vue est montrée par un pin', (
    tester,
  ) async {
    final controller = await _pumpMap(
      tester,
      zoom: 10,
      shapes: [
        SpotShape(
          spotId: 'zone',
          label: 'Zone',
          geometry: SpotCircle(toGeoPoint(_center), 80),
        ),
      ],
      onOpenGroup: (_) {},
    );
    expect(find.byType(ShroomPin), findsOneWidget);
    expect(find.text('Zone'), findsOneWidget);

    controller.move(_center, 17);
    await tester.pumpAndSettle();
    expect(find.byType(ShroomPin), findsNothing);
    expect(find.text('Zone'), findsOneWidget);
  });

  testWidgets('sans gestion des groupes, chaque point garde son pin', (
    tester,
  ) async {
    await _pumpMap(
      tester,
      zoom: 11,
      shapes: [_point('Cèpe'), _point('Girolle', east: 1)],
    );

    expect(find.byType(SpotGroupBadge), findsNothing);
    expect(find.byType(ShroomPin), findsNWidgets(2));
  });
}
