import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'catalog_model.dart';

abstract interface class CatalogRepository {
  Future<List<CatalogSpecies>> loadIndex();

  Future<SpeciesSheet> loadSheet(String id);
}

class AssetCatalogRepository implements CatalogRepository {
  const AssetCatalogRepository();

  static const assetRoot = 'assets/catalogue';

  @override
  Future<List<CatalogSpecies>> loadIndex() async {
    final jsonString = await rootBundle.loadString('$assetRoot/catalogue.json');
    return compute(parseCatalogueIndex, jsonString);
  }

  @override
  Future<SpeciesSheet> loadSheet(String id) async {
    final json = jsonDecode(
      await rootBundle.loadString('$assetRoot/species/$id.json'),
    ) as Map<String, dynamic>;
    return SpeciesSheet.fromJson(json);
  }
}

List<CatalogSpecies> parseCatalogueIndex(String jsonString) {
  final json = jsonDecode(jsonString) as Map<String, dynamic>;
  if (json['schemaVersion'] != 1) {
    throw const FormatException('Unsupported catalogue schema');
  }
  return [
    for (final entry in json['species'] as List)
      CatalogSpecies.fromJson(entry as Map<String, dynamic>),
  ];
}

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => const AssetCatalogRepository(),
);

final catalogIndexProvider = FutureProvider<List<CatalogSpecies>>(
  (ref) => ref.watch(catalogRepositoryProvider).loadIndex(),
);

final speciesSheetProvider = FutureProvider.autoDispose
    .family<SpeciesSheet, String>(
      (ref, id) => ref.watch(catalogRepositoryProvider).loadSheet(id),
    );

final currentMonthProvider = Provider<int>((ref) => DateTime.now().month);
