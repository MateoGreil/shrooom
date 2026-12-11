import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/shroom_icon.dart';

class MapOverlays extends StatelessWidget {
  const MapOverlays({
    super.key,
    this.activeFilterLabel,
    this.onOpenFilters,
    this.onRemoveFilter,
    required this.onMarkZone,
    required this.onRecenter,
  });

  final String? activeFilterLabel;
  final VoidCallback? onOpenFilters;
  final VoidCallback? onRemoveFilter;
  final VoidCallback onMarkZone;
  final VoidCallback onRecenter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    return SizedBox.expand(
      child: Stack(
        children: [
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
                    const Expanded(child: MapSearchField()),
                    MapFilterButton(onTap: onOpenFilters),
                  ],
                ),
                if (activeFilterLabel != null)
                  MapFilterChip(
                    label: activeFilterLabel!,
                    onRemove: onRemoveFilter,
                  ),
              ],
            ),
          ),
          Positioned(
            right: 16,
            bottom: 336,
            child: MapFab(
              icon: 'zone',
              semanticLabel: l10n.mapMarkZone,
              onTap: onMarkZone,
            ),
          ),
          Positioned(
            right: 16,
            bottom: 280,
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

class MapSearchField extends StatelessWidget {
  const MapSearchField({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppColors.cardShadow,
      ),
      child: TextField(
        style: const TextStyle(fontSize: 16.5, color: AppColors.muted),
        decoration: InputDecoration(
          hintText: l10n.mapSearchHint,
          hintStyle: const TextStyle(fontSize: 16.5, color: AppColors.muted),
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 14, right: 10),
            child: ShroomIcon('search', size: 18, color: AppColors.muted),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          contentPadding: const EdgeInsets.fromLTRB(0, 11, 14, 11),
          isDense: true,
          border: InputBorder.none,
        ),
      ),
    );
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
          color: Colors.transparent,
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
  const MapFilterChip({super.key, required this.label, this.onRemove});

  final String label;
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
            const ShroomIcon('mushroom', size: 17, color: AppColors.forest),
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
          color: Colors.transparent,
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
