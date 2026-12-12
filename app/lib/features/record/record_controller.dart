import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/geolocation.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';

enum LocationMode { pin, circle, polygon }

class DraftPhotoState {
  DraftPhotoState({
    required this.fileName,
    required this.thumbnail,
    this.latitude,
    this.longitude,
    this.takenAt,
  });

  final String fileName;
  final Uint8List thumbnail;
  final double? latitude;
  final double? longitude;
  final DateTime? takenAt;
}

enum RecordStep { photo, species, location }

/// Brouillon d'une trouvaille pendant le parcours d'enregistrement.
/// Les photos sont stockées en zone temporaire et promues au save.
class RecordDraft {
  RecordDraft({
    this.photos = const [],
    this.speciesQuery = '',
    this.selectedSpeciesId,
    this.selectedSpeciesName,
    this.uncertain = false,
    this.quantity = 1,
    this.locationMode = LocationMode.pin,
    this.pin,
    this.circleRadiusMeters = 80,
    this.polygonPoints = const [],
    this.locationSkipped = false,
    this.foundAt,
  });

  final List<DraftPhotoState> photos;
  final String speciesQuery;
  final String? selectedSpeciesId;
  final String? selectedSpeciesName;
  final bool uncertain;
  final int quantity;
  final LocationMode locationMode;
  final LatLng? pin;
  final double circleRadiusMeters;
  final List<LatLng> polygonPoints;
  final bool locationSkipped;
  final DateTime? foundAt;

  bool get hasSpecies =>
      selectedSpeciesName != null && selectedSpeciesName!.trim().isNotEmpty;

  bool get hasLocation =>
      !locationSkipped &&
      switch (locationMode) {
        LocationMode.pin => pin != null,
        LocationMode.circle => pin != null,
        LocationMode.polygon => polygonPoints.length >= 3,
      };

  SpotGeometry? get locationGeometry {
    if (!hasLocation) return null;
    switch (locationMode) {
      case LocationMode.pin:
        final p = pin!;
        return SpotPoint(GeoPoint(p.latitude, p.longitude));
      case LocationMode.circle:
        final p = pin!;
        return SpotCircle(
          GeoPoint(p.latitude, p.longitude),
          circleRadiusMeters,
        );
      case LocationMode.polygon:
        return SpotArea([
          for (final p in polygonPoints) GeoPoint(p.latitude, p.longitude),
        ]);
    }
  }

  RecordDraft copyWith({
    List<DraftPhotoState>? photos,
    String? speciesQuery,
    String? selectedSpeciesId,
    String? selectedSpeciesName,
    bool? uncertain,
    int? quantity,
    LocationMode? locationMode,
    LatLng? pin,
    double? circleRadiusMeters,
    List<LatLng>? polygonPoints,
    bool? locationSkipped,
    bool clearSelection = false,
    DateTime? foundAt,
  }) {
    return RecordDraft(
      photos: photos ?? this.photos,
      speciesQuery: speciesQuery ?? this.speciesQuery,
      selectedSpeciesId: clearSelection
          ? null
          : (selectedSpeciesId ?? this.selectedSpeciesId),
      selectedSpeciesName: clearSelection
          ? null
          : (selectedSpeciesName ?? this.selectedSpeciesName),
      uncertain: uncertain ?? this.uncertain,
      quantity: quantity ?? this.quantity,
      locationMode: locationMode ?? this.locationMode,
      pin: pin ?? this.pin,
      circleRadiusMeters: circleRadiusMeters ?? this.circleRadiusMeters,
      polygonPoints: polygonPoints ?? this.polygonPoints,
      locationSkipped: locationSkipped ?? this.locationSkipped,
      foundAt: foundAt ?? this.foundAt,
    );
  }
}

class RecordController extends Notifier<RecordDraft> {
  String? _createdSpeciesId;

  @override
  RecordDraft build() => RecordDraft();

  Future<void> addPhoto(
    Uint8List bytes, {
    String fileExtension = 'jpg',
    double? latitude,
    double? longitude,
    DateTime? takenAt,
  }) async {
    final store = ref.read(photoStoreProvider);
    final file = await store.saveTemporary(bytes, fileExtension: fileExtension);
    final fileName = file.uri.pathSegments.last;
    state = state.copyWith(
      photos: [
        ...state.photos,
        DraftPhotoState(
          fileName: fileName,
          thumbnail: bytes,
          latitude: latitude,
          longitude: longitude,
          takenAt: takenAt,
        ),
      ],
    );
  }

  Future<void> removePhoto(int index) async {
    if (index < 0 || index >= state.photos.length) return;
    final store = ref.read(photoStoreProvider);
    await store.deleteTemporary(state.photos[index].fileName);
    state = state.copyWith(
      photos: [
        ...state.photos.sublist(0, index),
        ...state.photos.sublist(index + 1),
      ],
    );
  }

  void setSpeciesQuery(String query) {
    final selected = state.selectedSpeciesName;
    final diverged = selected == null || _nameKey(query) != _nameKey(selected);
    state = state.copyWith(speciesQuery: query, clearSelection: diverged);
  }

  static String _nameKey(String name) => name.trim().toLowerCase();

  void selectSpecies({required String id, required String name}) {
    state = state.copyWith(selectedSpeciesId: id, selectedSpeciesName: name);
  }

  Future<void> createSpeciesFromQuery() async {
    final query = state.speciesQuery.trim();
    if (query.isEmpty) return;
    final repo = ref.read(speciesRepositoryProvider);
    final existed = await repo.findByName(query) != null;
    final entry = await repo.getOrCreateByName(query);
    if (!existed) _createdSpeciesId = entry.id;
    state = state.copyWith(
      selectedSpeciesId: entry.id,
      selectedSpeciesName: entry.name,
    );
  }

  void setUncertain(bool value) => state = state.copyWith(uncertain: value);
  void setFoundAt(DateTime value) => state = state.copyWith(foundAt: value);
  void setQuantity(int value) =>
      state = state.copyWith(quantity: value < 1 ? 1 : value);
  void setLocationMode(LocationMode mode) =>
      state = state.copyWith(locationMode: mode);
  void setPin(LatLng pin) => state = state.copyWith(pin: pin);
  void setCircleRadius(double meters) =>
      state = state.copyWith(circleRadiusMeters: meters < 10 ? 10 : meters);

  void addPolygonPoint(LatLng point) =>
      state = state.copyWith(polygonPoints: [...state.polygonPoints, point]);

  void replacePolygonPoint(int index, LatLng point) {
    if (index < 0 || index >= state.polygonPoints.length) return;
    state = state.copyWith(
      polygonPoints: [
        for (var i = 0; i < state.polygonPoints.length; i++)
          i == index ? point : state.polygonPoints[i],
      ],
    );
  }

  void undoLastPolygonPoint() {
    if (state.polygonPoints.isEmpty) return;
    state = state.copyWith(
      polygonPoints: state.polygonPoints.sublist(
        0,
        state.polygonPoints.length - 1,
      ),
    );
  }

  void clearPolygon() => state = state.copyWith(polygonPoints: const []);

  void skipLocation() => state = state.copyWith(locationSkipped: true);
  void unskipLocation() => state = state.copyWith(locationSkipped: false);

  Future<void> discard() async {
    final store = ref.read(photoStoreProvider);
    for (final photo in state.photos) {
      await store.deleteTemporary(photo.fileName);
    }
    final created = _createdSpeciesId;
    if (created != null) {
      await ref.read(speciesRepositoryProvider).deleteIfUnused(created);
    }
    ref.invalidateSelf();
  }

  /// Enregistre la trouvaille : crée/fusionne le spot si un lieu est fourni,
  /// sauvegarde la trouvaille rattachée, nettoie le brouillon.
  Future<void> save() async {
    final draft = state;
    if (!draft.hasSpecies) throw StateError('Cannot save without a species');

    final geometry = draft.locationGeometry;
    final findRepo = ref.read(findRepositoryProvider);
    await findRepo.saveWithSpot(geometry, (spotId) {
      return FindDraft(
        speciesId: draft.selectedSpeciesId!,
        spotId: spotId,
        latitude: geometryCenter(geometry)?.latitude,
        longitude: geometryCenter(geometry)?.longitude,
        quantity: draft.quantity,
        uncertain: draft.uncertain,
        foundAt: draft.foundAt ?? DateTime.now(),
        photos: [
          for (final p in draft.photos)
            DraftPhoto(
              fileName: p.fileName,
              latitude: p.latitude,
              longitude: p.longitude,
              takenAt: p.takenAt,
            ),
        ],
      );
    });
    ref.invalidateSelf();
  }
}

final recordControllerProvider =
    NotifierProvider.autoDispose<RecordController, RecordDraft>(
      RecordController.new,
    );

final currentLocationProvider = FutureProvider<LatLng?>((ref) async {
  final geo = ref.watch(geolocatorProvider);
  try {
    if (!await geo.isLocationServiceEnabled()) return null;
    var permission = await geo.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await geo.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    final pos = await geo.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(pos.latitude, pos.longitude);
  } on TimeoutException {
    return _lastKnown(geo);
  } catch (_) {
    return _lastKnown(geo);
  }
});

Future<LatLng?> _lastKnown(Geolocation geo) async {
  try {
    final pos = await geo.getLastKnownPosition();
    if (pos == null) return null;
    return LatLng(pos.latitude, pos.longitude);
  } catch (_) {
    return null;
  }
}
