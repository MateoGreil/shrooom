import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/db/database.dart';

abstract final class SpotPalette {
  static Color colorFor(String speciesId, List<SpeciesEntry> orderedSpecies) {
    final index = orderedSpecies.indexWhere((entry) => entry.id == speciesId);
    if (index < 0) return AppColors.muted;
    return AppColors.spotPalette[index % AppColors.spotPalette.length];
  }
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
