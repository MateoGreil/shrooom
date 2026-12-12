import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Wrapper Geolocator — surchargeable dans les tests.
abstract class Geolocation {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentPosition({
    required LocationSettings locationSettings,
  });
  Future<Position?> getLastKnownPosition();
  Stream<Position> positionStream();
}

class DeviceGeolocation implements Geolocation {
  const DeviceGeolocation();

  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<Position> getCurrentPosition({
    required LocationSettings locationSettings,
  }) => Geolocator.getCurrentPosition(locationSettings: locationSettings);

  @override
  Future<Position?> getLastKnownPosition() => Geolocator.getLastKnownPosition();

  @override
  Stream<Position> positionStream() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    ),
  );
}

final geolocatorProvider = Provider<Geolocation>(
  (ref) => const DeviceGeolocation(),
);

final currentLocationProvider = StreamProvider<LatLng?>((ref) async* {
  final geo = ref.watch(geolocatorProvider);
  try {
    if (!await geo.isLocationServiceEnabled()) {
      yield null;
      return;
    }
    var permission = await geo.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await geo.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      yield null;
      return;
    }
    final initial = await geo.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    yield LatLng(initial.latitude, initial.longitude);
    yield* geo.positionStream().map(
      (position) => LatLng(position.latitude, position.longitude),
    );
  } catch (_) {
    final last = await geo.getLastKnownPosition();
    yield last == null ? null : LatLng(last.latitude, last.longitude);
  }
});
