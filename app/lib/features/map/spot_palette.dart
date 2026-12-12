import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/db/database.dart';
import '../../data/repositories/find_repository.dart';
import '../../data/repositories/spot_repository.dart';
import '../../l10n/app_localizations.dart';

Color colorFor(String? speciesId, List<SpeciesEntry> orderedSpecies) {
  if (speciesId == null) return AppColors.muted;
  final index = orderedSpecies.indexWhere((entry) => entry.id == speciesId);
  if (index < 0) return AppColors.muted;
  return AppColors.spotPalette[index % AppColors.spotPalette.length];
}

String? dominantSpeciesId(String spotId, List<FindWithDetails> finds) {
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

SpeciesEntry? speciesById(List<SpeciesEntry> species, String? id) {
  if (id == null) return null;
  for (final entry in species) {
    if (entry.id == id) return entry;
  }
  return null;
}

class SpotAppearance {
  const SpotAppearance({required this.label, required this.color});

  final String label;
  final Color color;
}

SpotAppearance spotAppearance({
  required AppLocalizations l10n,
  required SpotWithParts spot,
  required List<FindWithDetails> finds,
  required List<SpeciesEntry> species,
}) {
  final dominantId = dominantSpeciesId(spot.spot.id, finds);
  return SpotAppearance(
    label: spotLabel(l10n, spot, speciesById(species, dominantId)),
    color: colorFor(dominantId, species),
  );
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
