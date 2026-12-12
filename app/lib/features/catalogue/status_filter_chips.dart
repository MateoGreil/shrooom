import 'package:flutter/material.dart';

import '../../data/catalog/catalog_model.dart';
import '../../data/catalog/species_status_filter.dart';
import '../../l10n/app_localizations.dart';
import 'edibility_presentation.dart';

enum StatusFilterChipsLayout { wrap, scroll }

class StatusFilterChips extends StatelessWidget {
  const StatusFilterChips({
    super.key,
    required this.status,
    required this.onEdibility,
    required this.onInSeason,
    required this.onFavorites,
    this.layout = StatusFilterChipsLayout.wrap,
    this.statusEnabled = true,
    this.inSeasonEnabled = true,
  });

  final SpeciesStatusFilter status;
  final ValueChanged<CatalogEdibility?> onEdibility;
  final VoidCallback onInSeason;
  final ValueChanged<bool>? onFavorites;
  final StatusFilterChipsLayout layout;
  final bool statusEnabled;
  final bool inSeasonEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chips = [
      FilterChip(
        avatar: const Icon(Icons.star_outline_rounded, size: 18),
        label: Text(l10n.catalogueFilterFavorites),
        selected: status.favoritesOnly,
        showCheckmark: false,
        onSelected: onFavorites,
      ),
      FilterChip(
        label: Text(l10n.catalogueFilterAll),
        selected: status.edibility == null,
        showCheckmark: false,
        onSelected: statusEnabled ? (_) => onEdibility(null) : null,
      ),
      for (final edibility in CatalogEdibility.values)
        FilterChip(
          label: Text(edibilityLabel(l10n, edibility)),
          selected: status.edibility == edibility,
          showCheckmark: false,
          onSelected: statusEnabled ? (_) => onEdibility(edibility) : null,
        ),
      FilterChip(
        label: Text(l10n.catalogueFilterInSeason),
        selected: status.inSeason,
        showCheckmark: false,
        onSelected: inSeasonEnabled ? (_) => onInSeason() : null,
      ),
    ];
    return switch (layout) {
      StatusFilterChipsLayout.wrap => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: chips,
      ),
      StatusFilterChipsLayout.scroll => SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (var i = 0; i < chips.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              chips[i],
            ],
          ],
        ),
      ),
    };
  }
}
