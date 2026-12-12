import 'package:geolocator/geolocator.dart';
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
}

final geolocatorProvider = Provider<Geolocation>(
  (ref) => const DeviceGeolocation(),
);
