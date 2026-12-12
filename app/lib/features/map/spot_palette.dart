import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/db/database.dart';
import '../../data/repositories/find_repository.dart';
import '../../data/repositories/spot_repository.dart';
import '../../l10n/app_localizations.dart';

abstract final class SpotPalette {
  static Color colorFor(String speciesId, List<SpeciesEntry> orderedSpecies) {
    final index = orderedSpecies.indexWhere((entry) => entry.id == speciesId);
    if (index < 0) return AppColors.muted;
    return AppColors.spotPalette[index % AppColors.spotPalette.length];
  }

  static String? dominantSpeciesId(String spotId, List<FindWithDetails> finds) {
    final counts = <String, int>{};
    for (final item in finds) {
      if (item.find.spotId != spotId) continue;
      counts[item.find.speciesId] = (counts[item.find.speciesId] ?? 0) + 1;
    }
    String? dominantId;
    var best = 0;
    counts.forEach((speciesId, count) {
      if (count > best) {
        dominantId = speciesId;
        best = count;
      }
    });
    return dominantId;
  }

  static SpeciesEntry? speciesById(List<SpeciesEntry> species, String? id) {
    if (id == null) return null;
    for (final entry in species) {
      if (entry.id == id) return entry;
    }
    return null;
  }
}

String spotLabel(
  AppLocalizations l10n,
  SpotWithParts spot,
  SpeciesEntry? species,
) {
  final spotName = spot.spot.name;
  final speciesName = species?.name;
  if (spotName != null && speciesName != null) {
    return l10n.spotLabelWithSpecies(spotName, speciesName);
  }
  return spotName ?? speciesName ?? l10n.spotPageTitle;
}

extension SpeciesPluralLabel on SpeciesEntry {
  String get label {
    final name = this.name.trim();
    if (name.endsWith('eau') ||
        name.endsWith('ou') ||
        name.endsWith('s') ||
        name.endsWith('x')) {
      return name;
    }
    return '${name}s';
  }
}
