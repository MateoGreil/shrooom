import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/db/database.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/shroom_icon.dart';
import 'map_filters.dart';

class MapFilterChipData {
  const MapFilterChipData({
    required this.label,
    required this.onRemove,
    this.leading,
  });

  final String label;
  final VoidCallback onRemove;
  final Widget? leading;
}

class MapOverlays extends StatelessWidget {
  const MapOverlays({
    super.key,
    required this.activeFilters,
    required this.onRecenter,
    required this.species,
    this.onOpenFilters,
    this.showNoMatch = false,
  });

  final List<MapFilterChipData> activeFilters;
  final List<SpeciesEntry> species;
  final VoidCallback? onOpenFilters;
  final VoidCallback onRecenter;
  final bool showNoMatch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    return SizedBox.expand(
      child: Stack(
        children: [
          if (showNoMatch) const Center(child: MapNoMatchMessage()),
          Positioned(
            top: topInset + 10,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Row(
                  spacing: 10,
                  children: [
                    Expanded(child: MapSearchField(species: species)),
                    MapFilterButton(onTap: onOpenFilters),
                  ],
                ),
                if (activeFilters.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final filter in activeFilters)
                        MapFilterChip(
                          label: filter.label,
                          leading: filter.leading,
                          onRemove: filter.onRemove,
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Positioned(
            right: 16,
            bottom: 12,
            child: MapFab(
              icon: 'crosshair',
              semanticLabel: l10n.semanticsRecenter,
              onTap: onRecenter,
            ),
          ),
        ],
      ),
    );
  }
}

class MapSearchField extends ConsumerStatefulWidget {
  const MapSearchField({super.key, required this.species});

  final List<SpeciesEntry> species;

  @override
  ConsumerState<MapSearchField> createState() => _MapSearchFieldState();
}

class _MapSearchFieldState extends ConsumerState<MapSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = _controller.text.trim().toLowerCase();
    final matches = query.isEmpty
        ? const <SpeciesEntry>[]
        : widget.species
              .where((entry) => entry.name.toLowerCase().contains(query))
              .take(4)
              .toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: AppColors.cardShadow,
          ),
          child: TextField(
            controller: _controller,
            style: const TextStyle(fontSize: 16.5, color: AppColors.ink),
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (matches.isNotEmpty) _apply(matches.first);
            },
            decoration: InputDecoration(
              hintText: l10n.mapSearchHint,
              hintStyle: const TextStyle(
                fontSize: 16.5,
                color: AppColors.muted,
              ),
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 14, right: 10),
                child: ShroomIcon('search', size: 18, color: AppColors.muted),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 0,
                minHeight: 0,
              ),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.semanticsClearSearch,
                      onPressed: () => setState(_controller.clear),
                      icon: const ShroomIcon(
                        'x',
                        size: 18,
                        color: AppColors.muted,
                      ),
                    ),
              contentPadding: const EdgeInsets.fromLTRB(0, 11, 14, 11),
              isDense: true,
              border: InputBorder.none,
            ),
          ),
        ),
        if (query.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: AppColors.cardShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: matches.isEmpty
                  ? [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Text(
                          l10n.mapSearchNoResult,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ]
                  : [
                      for (final entry in matches)
                        InkWell(
                          onTap: () => _apply(entry),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Text(
                              entry.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                    ],
            ),
          ),
        ],
      ],
    );
  }

  void _apply(SpeciesEntry entry) {
    FocusScope.of(context).unfocus();
    ref.read(mapFiltersProvider.notifier).selectSpecies(entry.id);
    setState(_controller.clear);
  }
}

class MapFilterButton extends StatelessWidget {
  const MapFilterButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).mapFilterSpots,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppColors.liftShadow,
        ),
        child: Material(
          color: AppColors.clear,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: const SizedBox(
              width: 46,
              height: 46,
              child: Center(
                child: ShroomIcon('list', size: 20, color: AppColors.forest),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MapFilterChip extends StatelessWidget {
  const MapFilterChip({
    super.key,
    required this.label,
    this.leading,
    this.onRemove,
  });

  final String label;
  final Widget? leading;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.forestLine),
        boxShadow: AppColors.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 7, 7, 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            ?leading,
            Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.forestDeep,
              ),
            ),
            _ChipRemoveButton(onTap: onRemove),
          ],
        ),
      ),
    );
  }
}

class _ChipRemoveButton extends StatelessWidget {
  const _ChipRemoveButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).mapRemoveFilter,
      child: Material(
        color: AppColors.forestTint,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: const SizedBox(
            width: 30,
            height: 30,
            child: Center(
              child: ShroomIcon('close', size: 15, color: AppColors.forestDeep),
            ),
          ),
        ),
      ),
    );
  }
}

class MapFab extends StatelessWidget {
  const MapFab({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final String icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          boxShadow: AppColors.liftShadow,
        ),
        child: Material(
          color: AppColors.clear,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: ShroomIcon(icon, size: 21, color: AppColors.forest),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MapNoMatchMessage extends StatelessWidget {
  const MapNoMatchMessage({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 32),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppColors.cardShadow,
        ),
        child: Text(
          AppLocalizations.of(context).mapNoMatch,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
