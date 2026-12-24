import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geometry/geometry_ops.dart';
import '../../core/geometry/spot_geometry.dart';
import '../../data/repositories/spot_repository.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../record/record_draft_guard.dart';
import 'map_filters.dart';

class MapFocusRequest {
  const MapFocusRequest(this.id, this.points);

  final int id;
  final List<GeoPoint> points;
}

class MapFocusController extends Notifier<MapFocusRequest?> {
  int _lastId = 0;

  @override
  MapFocusRequest? build() => null;

  void focus(List<GeoPoint> points) =>
      state = MapFocusRequest(++_lastId, points);
}

final mapFocusProvider = NotifierProvider<MapFocusController, MapFocusRequest?>(
  MapFocusController.new,
);

List<GeoPoint> spotOutline(SpotWithParts spot) => [
  for (final part in spot.parts) ...geometryOutline(part.geometry),
];

Future<void> showOnMap(
  BuildContext context,
  WidgetRef ref, {
  required String? speciesId,
  List<GeoPoint>? focus,
}) async {
  if (hasDraftInput(ref) && !await confirmDiscardDraft(context, ref)) {
    return;
  }
  if (!context.mounted) return;
  if (focus != null && focus.isNotEmpty) {
    ref.read(mapFocusProvider.notifier).focus(focus);
  }
  ref.read(mapFiltersProvider.notifier).showSpecies(speciesId);
  ref.read(tabIndexProvider.notifier).select(2);
  Navigator.of(context).popUntil((route) => route.isFirst);
}
