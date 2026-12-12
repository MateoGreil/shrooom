import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/catalog/catalog_model.dart';
import '../../l10n/app_localizations.dart';

class EdibilityStyle {
  const EdibilityStyle({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

EdibilityStyle edibilityBannerStyle(CatalogEdibility value) => switch (value) {
  CatalogEdibility.edible => const EdibilityStyle(
    background: AppColors.okBg,
    foreground: AppColors.onForest,
  ),
  CatalogEdibility.poisonous => const EdibilityStyle(
    background: AppColors.toxicBg,
    foreground: AppColors.onForest,
  ),
  CatalogEdibility.deadly => const EdibilityStyle(
    background: AppColors.deadlyBg,
    foreground: AppColors.onForest,
  ),
  CatalogEdibility.disputed => const EdibilityStyle(
    background: AppColors.terra,
    foreground: AppColors.onForest,
  ),
  CatalogEdibility.unknown => const EdibilityStyle(
    background: AppColors.surfaceAlt,
    foreground: AppColors.ink,
  ),
};

EdibilityStyle edibilityPillStyle(CatalogEdibility value) => switch (value) {
  CatalogEdibility.edible => const EdibilityStyle(
    background: AppColors.forestTint,
    foreground: AppColors.forestDeep,
  ),
  CatalogEdibility.poisonous => const EdibilityStyle(
    background: AppColors.toxicTint,
    foreground: AppColors.toxicInk,
  ),
  CatalogEdibility.deadly => const EdibilityStyle(
    background: AppColors.deadlyTint,
    foreground: AppColors.deadlyInk,
  ),
  CatalogEdibility.disputed => const EdibilityStyle(
    background: AppColors.terraTint,
    foreground: AppColors.terraInk,
  ),
  CatalogEdibility.unknown => const EdibilityStyle(
    background: AppColors.surfaceAlt,
    foreground: AppColors.muted,
  ),
};

String edibilityLabel(AppLocalizations l10n, CatalogEdibility value) =>
    switch (value) {
      CatalogEdibility.edible => l10n.edibilityEdible,
      CatalogEdibility.poisonous => l10n.edibilityPoisonous,
      CatalogEdibility.deadly => l10n.edibilityDeadly,
      CatalogEdibility.disputed => l10n.edibilityDisputed,
      CatalogEdibility.unknown => l10n.edibilityUnknown,
    };

String? edibilityExplanation(
  AppLocalizations l10n,
  SpeciesEdibility edibility,
) {
  if (edibility.value == CatalogEdibility.disputed) {
    return l10n.edibilityDisputedExplain;
  }
  if (edibility.value == CatalogEdibility.unknown) {
    return l10n.edibilityUnknownExplain;
  }
  if (edibility.conflict) {
    return switch (edibility.value) {
      CatalogEdibility.deadly => l10n.edibilityDeadlyConflictExplain,
      CatalogEdibility.poisonous => l10n.edibilityToxicConflictExplain,
      _ => l10n.edibilityDisputedExplain,
    };
  }
  return null;
}

List<String> edibilityFlagLabels(AppLocalizations l10n, List<String> flags) {
  final labels = {
    'choice': l10n.edibilityFlagChoice,
    'requiresCooking': l10n.edibilityFlagRequiresCooking,
    'caution': l10n.edibilityFlagCaution,
    'allergenic': l10n.edibilityFlagAllergenic,
  };
  return [for (final flag in flags) ?labels[flag]];
}

String ecologyLabel(AppLocalizations l10n, CatalogEcology ecology) =>
    switch (ecology) {
      CatalogEcology.mycorrhizal => l10n.sheetEcologyMycorrhizal,
      CatalogEcology.saprotrophic => l10n.sheetEcologySaprotrophic,
      CatalogEcology.parasitic => l10n.sheetEcologyParasitic,
    };
