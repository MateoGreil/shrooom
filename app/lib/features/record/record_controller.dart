import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/photos/photo_capture.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../data/catalog/catalog_model.dart';
import '../../data/photo_store.dart';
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

class RecordDraft {
  RecordDraft({
    this.photos = const [],
    this.selectedSpecies,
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
  final CatalogSpecies? selectedSpecies;
  final bool uncertain;
  final int quantity;
  final LocationMode locationMode;
  final LatLng? pin;
  final double circleRadiusMeters;
  final List<LatLng> polygonPoints;
  final bool locationSkipped;
  final DateTime? foundAt;

  bool get hasSpecies => selectedSpecies != null;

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
    CatalogSpecies? selectedSpecies,
    bool? uncertain,
    int? quantity,
    LocationMode? locationMode,
    LatLng? pin,
    double? circleRadiusMeters,
    List<LatLng>? polygonPoints,
    bool? locationSkipped,
    DateTime? foundAt,
  }) {
    return RecordDraft(
      photos: photos ?? this.photos,
      selectedSpecies: selectedSpecies ?? this.selectedSpecies,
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
  @override
  RecordDraft build() => RecordDraft();

  Future<void> addPhotosWithExif(List<CapturedPhoto> photos) async {
    final draft = state;
    var pin = draft.pin;
    var foundAt = draft.foundAt;
    final imported = <DraftPhotoState>[];
    for (final photo in photos) {
      final bytes = await photo.file.readAsBytes();
      if (pin == null && photo.latitude != null && photo.longitude != null) {
        pin = LatLng(photo.latitude!, photo.longitude!);
      }
      if (foundAt == null && photo.takenAt != null) foundAt = photo.takenAt;
      imported.add(
        DraftPhotoState(
          fileName: photo.file.uri.pathSegments.last,
          thumbnail: await previewBytes(bytes),
          latitude: photo.latitude,
          longitude: photo.longitude,
          takenAt: photo.takenAt,
        ),
      );
    }
    if (imported.isEmpty) return;
    final current = state;
    state = current.copyWith(
      photos: [...current.photos, ...imported],
      pin: current.pin ?? pin,
      foundAt: current.foundAt ?? foundAt,
    );
  }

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

  void selectSpecies(CatalogSpecies species) =>
      state = state.copyWith(selectedSpecies: species);

  void setUncertain(bool value) => state = state.copyWith(uncertain: value);
  void setFoundAt(DateTime value) => state = state.copyWith(foundAt: value);
  void setQuantity(int value) =>
      state = state.copyWith(quantity: value < 1 ? 1 : value);
  void setLocationMode(LocationMode mode) =>
      state = state.copyWith(locationMode: mode);
  void loadGeometry(SpotGeometry geometry) {
    state = switch (geometry) {
      SpotPoint(:final center) => state.copyWith(
        locationMode: LocationMode.pin,
        pin: LatLng(center.latitude, center.longitude),
        polygonPoints: const [],
      ),
      SpotCircle(:final center, :final radiusMeters) => state.copyWith(
        locationMode: LocationMode.circle,
        pin: LatLng(center.latitude, center.longitude),
        circleRadiusMeters: radiusMeters,
        polygonPoints: const [],
      ),
      SpotArea(:final points) => state.copyWith(
        locationMode: LocationMode.polygon,
        polygonPoints: [
          for (final p in points) LatLng(p.latitude, p.longitude),
        ],
      ),
    };
  }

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
    ref.invalidateSelf();
  }

  Future<void> save() async {
    final draft = state;
    final species = draft.selectedSpecies;
    if (species == null) throw StateError('Cannot save without a species');

    final geometry = draft.locationGeometry;
    final findRepo = ref.read(findRepositoryProvider);
    await findRepo.saveWithSpot(species, geometry, (speciesId, spotId) {
      return FindDraft(
        speciesId: speciesId,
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
