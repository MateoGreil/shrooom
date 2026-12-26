import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/photo_location.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../core/photos/photo_capture.dart';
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

  bool get hasLocation => latitude != null && longitude != null;

  LatLng get location => LatLng(latitude!, longitude!);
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
    Set<String>? ignoredPhotoLocationIds,
    List<LatLng>? manualLocationPoints,
    this.photoLocationsEnabled = true,
  }) : ignoredPhotoLocationIds = Set.of(ignoredPhotoLocationIds ?? const {}),
       manualLocationPoints = List.of(manualLocationPoints ?? const []);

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
  final Set<String> ignoredPhotoLocationIds;
  final List<LatLng> manualLocationPoints;
  final bool photoLocationsEnabled;

  bool get hasSpecies => selectedSpecies != null;

  int get photoLocationCount =>
      photos.where((photo) => photo.hasLocation).length;

  bool get usesPhotoLocations =>
      photoLocationsEnabled &&
      photoLocationCount > 0 &&
      (photos.length > 1 ||
          ignoredPhotoLocationIds.isNotEmpty ||
          manualLocationPoints.isNotEmpty);

  List<DraftPhotoState> get locatedPhotos => [
    for (final photo in photos)
      if (photo.hasLocation &&
          !ignoredPhotoLocationIds.contains(photo.fileName))
        photo,
  ];

  List<LatLng> get photoLocationPoints => [
    for (final photo in locatedPhotos) photo.location,
  ];

  List<LatLng> get locationPoints {
    if (!usesPhotoLocations) return [?pin];
    return [...photoLocationPoints, ...manualLocationPoints];
  }

  bool get hasLocation => locationGeometries.isNotEmpty;

  List<SpotGeometry> get locationGeometries {
    if (locationSkipped) return const [];
    final points = locationPoints;
    switch (locationMode) {
      case LocationMode.pin:
        return [
          for (final point in points)
            SpotPoint(GeoPoint(point.latitude, point.longitude)),
        ];
      case LocationMode.circle:
        if (usesPhotoLocations) {
          final circle = minimumEnclosingCircle([
            for (final point in points)
              GeoPoint(point.latitude, point.longitude),
          ]);
          return [?circle];
        }
        final center = pin;
        return [
          if (center != null)
            SpotCircle(
              GeoPoint(center.latitude, center.longitude),
              circleRadiusMeters,
            ),
        ];
      case LocationMode.polygon:
        final vertices = usesPhotoLocations
            ? convexHull([
                for (final point in points)
                  GeoPoint(point.latitude, point.longitude),
              ])
            : polygonPoints
                  .map((point) => GeoPoint(point.latitude, point.longitude))
                  .toList();
        return [if (vertices.length >= 3) SpotArea(vertices)];
    }
  }

  SpotGeometry? get locationGeometry => locationGeometries.firstOrNull;

  GeoPoint? get locationCenter {
    final geometries = locationGeometries;
    if (geometries.isEmpty) return null;
    if (geometries.length == 1) return geometryCenter(geometries.single);
    return boundingBoxCenter(geometries);
  }

  RecordDraft copyWith({
    List<DraftPhotoState>? photos,
    CatalogSpecies? selectedSpecies,
    bool? uncertain,
    int? quantity,
    LocationMode? locationMode,
    LatLng? pin,
    bool resetPin = false,
    double? circleRadiusMeters,
    List<LatLng>? polygonPoints,
    bool? locationSkipped,
    DateTime? foundAt,
    Set<String>? ignoredPhotoLocationIds,
    List<LatLng>? manualLocationPoints,
    bool? photoLocationsEnabled,
  }) {
    return RecordDraft(
      photos: photos ?? this.photos,
      selectedSpecies: selectedSpecies ?? this.selectedSpecies,
      uncertain: uncertain ?? this.uncertain,
      quantity: quantity ?? this.quantity,
      locationMode: locationMode ?? this.locationMode,
      pin: resetPin ? pin : (pin ?? this.pin),
      circleRadiusMeters: circleRadiusMeters ?? this.circleRadiusMeters,
      polygonPoints: polygonPoints ?? this.polygonPoints,
      locationSkipped: locationSkipped ?? this.locationSkipped,
      foundAt: foundAt ?? this.foundAt,
      ignoredPhotoLocationIds:
          ignoredPhotoLocationIds ?? this.ignoredPhotoLocationIds,
      manualLocationPoints: manualLocationPoints ?? this.manualLocationPoints,
      photoLocationsEnabled:
          photoLocationsEnabled ?? this.photoLocationsEnabled,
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
    final photoPin = latitude != null && longitude != null
        ? LatLng(latitude, longitude)
        : null;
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
      pin: state.pin ?? photoPin,
      foundAt: state.foundAt ?? takenAt,
    );
  }

  Future<void> removePhoto(int index) async {
    if (index < 0 || index >= state.photos.length) return;
    final store = ref.read(photoStoreProvider);
    final draft = state;
    final removed = draft.photos[index];
    final wasPhotoMode = draft.usesPhotoLocations;
    await store.deleteTemporary(removed.fileName);
    final ignored = Set<String>.of(draft.ignoredPhotoLocationIds)
      ..remove(removed.fileName);
    final photos = [
      ...draft.photos.sublist(0, index),
      ...draft.photos.sublist(index + 1),
    ];
    final remaining = [
      for (final photo in photos)
        if (photo.hasLocation && !ignored.contains(photo.fileName))
          photo.location,
      ...draft.manualLocationPoints,
    ];
    state = draft.copyWith(
      photos: photos,
      ignoredPhotoLocationIds: ignored,
      pin: wasPhotoMode && remaining.isNotEmpty ? remaining.first : null,
      resetPin: wasPhotoMode,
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
        manualLocationPoints: const [],
        photoLocationsEnabled: false,
      ),
      SpotCircle(:final center, :final radiusMeters) => state.copyWith(
        locationMode: LocationMode.circle,
        pin: LatLng(center.latitude, center.longitude),
        circleRadiusMeters: radiusMeters,
        polygonPoints: const [],
        manualLocationPoints: const [],
        photoLocationsEnabled: false,
      ),
      SpotArea(:final points) => state.copyWith(
        locationMode: LocationMode.polygon,
        polygonPoints: [
          for (final point in points) LatLng(point.latitude, point.longitude),
        ],
        manualLocationPoints: const [],
        photoLocationsEnabled: false,
      ),
    };
  }

  void setPin(LatLng pin) =>
      state = state.copyWith(pin: pin, photoLocationsEnabled: false);

  void setCircleRadius(double meters) => state = state.copyWith(
    circleRadiusMeters: meters < 10 ? 10 : meters,
    photoLocationsEnabled: false,
  );

  void addPolygonPoint(LatLng point) => state = state.copyWith(
    polygonPoints: [...state.polygonPoints, point],
    photoLocationsEnabled: false,
  );

  void replacePolygonPoint(int index, LatLng point) {
    if (index < 0 || index >= state.polygonPoints.length) return;
    state = state.copyWith(
      polygonPoints: [
        for (var i = 0; i < state.polygonPoints.length; i++)
          i == index ? point : state.polygonPoints[i],
      ],
      photoLocationsEnabled: false,
    );
  }

  void undoLastPolygonPoint() {
    if (state.polygonPoints.isEmpty) return;
    state = state.copyWith(
      polygonPoints: state.polygonPoints.sublist(
        0,
        state.polygonPoints.length - 1,
      ),
      photoLocationsEnabled: false,
    );
  }

  void clearPolygon() => state = state.copyWith(
    polygonPoints: const [],
    photoLocationsEnabled: false,
  );

  void addLocationPoint(LatLng point) {
    if (!state.usesPhotoLocations) {
      setPin(point);
      return;
    }
    state = state.copyWith(
      manualLocationPoints: [...state.manualLocationPoints, point],
    );
  }

  void removeLocationPoint(int index) {
    final draft = state;
    if (!draft.usesPhotoLocations) return;
    final photoPoints = draft.photoLocationPoints;
    if (index < 0 || index >= draft.locationPoints.length) return;
    if (index < photoPoints.length) {
      final photo = draft.locatedPhotos[index];
      final ignored = Set<String>.of(draft.ignoredPhotoLocationIds)
        ..add(photo.fileName);
      final remaining = [
        for (var i = 0; i < draft.photoLocationPoints.length; i++)
          if (i != index) draft.photoLocationPoints[i],
        ...draft.manualLocationPoints,
      ];
      state = draft.copyWith(
        ignoredPhotoLocationIds: ignored,
        pin: remaining.firstOrNull,
        resetPin: remaining.isEmpty,
      );
      return;
    }
    final manualIndex = index - photoPoints.length;
    final manual = List<LatLng>.of(draft.manualLocationPoints)
      ..removeAt(manualIndex);
    final remaining = [...draft.photoLocationPoints, ...manual];
    state = draft.copyWith(
      manualLocationPoints: manual,
      pin: remaining.isNotEmpty ? remaining.first : null,
      resetPin: remaining.isEmpty,
    );
  }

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

    final geometries = draft.locationGeometries;
    final center = draft.locationCenter;
    final findRepo = ref.read(findRepositoryProvider);
    await findRepo.saveWithSpotGeometries(species, geometries, (
      speciesId,
      spotId,
    ) {
      return FindDraft(
        speciesId: speciesId,
        spotId: spotId,
        latitude: center?.latitude,
        longitude: center?.longitude,
        quantity: draft.quantity,
        uncertain: draft.uncertain,
        foundAt: draft.foundAt ?? DateTime.now(),
        photos: [
          for (final photo in draft.photos)
            DraftPhoto(
              fileName: photo.fileName,
              latitude: photo.latitude,
              longitude: photo.longitude,
              takenAt: photo.takenAt,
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
