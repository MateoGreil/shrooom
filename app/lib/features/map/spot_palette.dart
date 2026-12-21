import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/db/database.dart';
import '../../data/repositories/spot_repository.dart';
import '../../l10n/app_localizations.dart';

Color colorFor(String? speciesId, List<SpeciesEntry> orderedSpecies) {
  if (speciesId == null) return AppColors.muted;
  final index = orderedSpecies.indexWhere((entry) => entry.id == speciesId);
  if (index < 0) return AppColors.muted;
  return AppColors.spotPalette[index % AppColors.spotPalette.length];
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
  required List<SpeciesEntry> species,
}) {
  final speciesId = spot.spot.speciesId;
  return SpotAppearance(
    label: spotLabel(l10n, spot, speciesById(species, speciesId)),
    color: colorFor(speciesId, species),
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
