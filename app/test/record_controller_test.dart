import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:shrooom/core/photos/photo_capture.dart';
import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/features/record/record_controller.dart';

import 'support/catalog_fixtures.dart';
import 'support/widget_test_support.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a photo batch fills the draft once and saves every photo', () async {
    final db = openTestDatabase();
    final tempDir = Directory.systemTemp.createTempSync('shrooom_controller');
    addTearDown(() => tempDir.deleteSync(recursive: true));
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        photoStoreDirProvider.overrideWithValue(tempDir),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(db.close);
    final subscription = container.listen(recordControllerProvider, (_, _) {});
    addTearDown(subscription.close);

    final store = container.read(photoStoreProvider);
    final controller = container.read(recordControllerProvider.notifier);
    Future<CapturedPhoto> photo({
      double? latitude,
      double? longitude,
      DateTime? takenAt,
    }) async => CapturedPhoto(
      file: await store.saveTemporary(
        File('test/fixtures/no_gps.jpg').readAsBytesSync(),
        fileExtension: 'jpg',
      ),
      latitude: latitude,
      longitude: longitude,
      takenAt: takenAt,
    );

    await controller.addPhotosWithExif([
      await photo(),
      await photo(
        latitude: 48.856575,
        longitude: 2.352219,
        takenAt: DateTime(2026, 10, 14, 9, 41),
      ),
      await photo(latitude: 10, longitude: 20, takenAt: DateTime(2025)),
    ]);

    final draft = container.read(recordControllerProvider);
    expect(draft.photos, hasLength(3));
    expect(draft.pin, const LatLng(48.856575, 2.352219));
    expect(draft.foundAt, DateTime(2026, 10, 14, 9, 41));

    controller.selectSpecies(fixtureCepe);
    await controller.save();

    final find = (await db.select(db.findsTable).get()).single;
    expect(find.latitude, closeTo(29.4282875, 0.0001));
    expect(find.longitude, closeTo(11.1761095, 0.0001));
    expect(find.foundAt, DateTime(2026, 10, 14, 9, 41));
    final spot = await (db.select(db.spotsTable)).getSingle();
    final parts = await (db.select(
      db.spotPartsTable,
    )..where((table) => table.spotId.equals(spot.id))).get();
    expect(parts, hasLength(2));
    final photos = await db.select(db.findPhotosTable).get();
    expect(photos.map((p) => p.latitude), [null, 48.856575, 10.0]);
    expect(photos.map((p) => p.takenAt), [
      null,
      DateTime(2026, 10, 14, 9, 41),
      DateTime(2025),
    ]);
    expect(
      photos.every((p) => store.permanentFile(p.fileName) != null),
      isTrue,
    );
  });

  test('loadGeometry seeds the location draft from an existing shape', () {
    final db = openTestDatabase();
    final tempDir = Directory.systemTemp.createTempSync('shrooom_geometry');
    addTearDown(() => tempDir.deleteSync(recursive: true));
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        photoStoreDirProvider.overrideWithValue(tempDir),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(db.close);
    final subscription = container.listen(recordControllerProvider, (_, _) {});
    addTearDown(subscription.close);
    final controller = container.read(recordControllerProvider.notifier);

    controller.loadGeometry(const SpotCircle(GeoPoint(48.4, 2.7), 120));
    var draft = container.read(recordControllerProvider);
    expect(draft.locationMode, LocationMode.circle);
    expect(draft.pin, const LatLng(48.4, 2.7));
    expect(draft.circleRadiusMeters, 120);
    expect(draft.locationGeometry, isA<SpotCircle>());

    controller.loadGeometry(
      const SpotArea([
        GeoPoint(48.4, 2.7),
        GeoPoint(48.401, 2.7),
        GeoPoint(48.401, 2.702),
      ]),
    );
    draft = container.read(recordControllerProvider);
    expect(draft.locationMode, LocationMode.polygon);
    expect(draft.polygonPoints, hasLength(3));
    expect(draft.hasLocation, isTrue);
    expect(draft.locationGeometry, isA<SpotArea>());

    controller.loadGeometry(const SpotPoint(GeoPoint(10, 20)));
    draft = container.read(recordControllerProvider);
    expect(draft.locationMode, LocationMode.pin);
    expect(draft.pin, const LatLng(10, 20));
    expect(draft.polygonPoints, isEmpty);
    expect(draft.locationGeometry, isA<SpotPoint>());
  });
}
