import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:shrooom/core/geometry/spot_geometry.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/features/record/record_controller.dart';

void main() {
  test('multiple photo positions drive all three location modes', () {
    final draft = RecordDraft(
      photos: [
        _photo('a', 48.0, 2.0),
        _photo('b', 48.0, 2.01),
        _photo('c', 48.01, 2.0),
        _photo('interior', 48.002, 2.002),
        _photo('without-gps'),
      ],
    );

    expect(draft.usesPhotoLocations, isTrue);
    expect(draft.locationPoints, hasLength(4));
    expect(draft.locationGeometries, hasLength(4));

    final circleDraft = draft.copyWith(locationMode: LocationMode.circle);
    final circle = circleDraft.locationGeometry! as SpotCircle;
    expect(circleDraft.locationGeometries, hasLength(1));
    expect(circle.radiusMeters, greaterThan(0));

    final areaDraft = draft.copyWith(locationMode: LocationMode.polygon);
    final area = areaDraft.locationGeometry! as SpotArea;
    expect(area.points, hasLength(3));
    expect(areaDraft.locationGeometries, hasLength(1));
  });

  test(
    'removing a photo point updates every mode without removing the photo',
    () async {
      final tempDir = Directory.systemTemp.createTempSync(
        'shrooom_photo_locations',
      );
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final container = ProviderContainer(
        overrides: [photoStoreDirProvider.overrideWithValue(tempDir)],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        recordControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final controller = container.read(recordControllerProvider.notifier);

      await controller.addPhoto(Uint8List(0), latitude: 48.0, longitude: 2.0);
      await controller.addPhoto(Uint8List(0), latitude: 48.0, longitude: 2.01);
      await controller.addPhoto(Uint8List(0), latitude: 48.01, longitude: 2.0);

      controller.removeLocationPoint(1);
      var draft = container.read(recordControllerProvider);
      expect(draft.photos, hasLength(3));
      expect(draft.locationPoints, hasLength(2));
      expect(draft.locationGeometries, hasLength(2));

      controller.setLocationMode(LocationMode.circle);
      draft = container.read(recordControllerProvider);
      expect(draft.locationPoints, hasLength(2));
      expect(draft.locationGeometry, isA<SpotCircle>());

      controller.setLocationMode(LocationMode.polygon);
      draft = container.read(recordControllerProvider);
      expect(draft.locationPoints, hasLength(2));
      expect(draft.hasLocation, isFalse);
    },
  );

  test('several photos with one GPS still use the photo location mode', () {
    final draft = RecordDraft(
      photos: [_photo('located', 48.0, 2.0), _photo('without-gps')],
      pin: const LatLng(48.0, 2.0),
    );

    expect(draft.usesPhotoLocations, isTrue);
    expect(draft.locationPoints, hasLength(1));
    expect(draft.locationGeometries, hasLength(1));
  });

  test(
    'one geolocated photo keeps the original editable location behavior',
    () {
      final draft = RecordDraft(
        photos: [_photo('only', 48.0, 2.0)],
        pin: const LatLng(48.0, 2.0),
      );

      expect(draft.usesPhotoLocations, isFalse);
      expect(draft.locationGeometries, hasLength(1));
      final circle =
          draft.copyWith(locationMode: LocationMode.circle).locationGeometry!
              as SpotCircle;
      expect(circle.radiusMeters, 80);
    },
  );
}

DraftPhotoState _photo(String name, [double? latitude, double? longitude]) =>
    DraftPhotoState(
      fileName: name,
      thumbnail: Uint8List(0),
      latitude: latitude,
      longitude: longitude,
    );
