import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import 'shroom_icon.dart';

class TabIndex extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final tabIndexProvider = NotifierProvider<TabIndex, int>(TabIndex.new);

class _TabSpec {
  const _TabSpec(this.icon, this.label);

  final String icon;
  final String label;
}

List<_TabSpec> _tabs(AppLocalizations l10n) => [
  _TabSpec('house', l10n.tabHome),
  _TabSpec('mushroom', l10n.tabMushrooms),
  _TabSpec('map', l10n.tabMap),
];

/// Barre d'onglets basse de la planche : surface pleine largeur,
/// filet supérieur, icône + libellé, sélection verte.
/// Se place en `bottomNavigationBar` (ancrée) ou dans une Stack
/// en bas de l'écran (variante flottante de la carte).
class ShroomTabBar extends ConsumerWidget {
  const ShroomTabBar({super.key, this.onTabTap});

  final VoidCallback? onTabTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tabs = _tabs(l10n);
    final current = ref.watch(tabIndexProvider);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 5, 6, 6),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: _TabButton(
                  spec: tabs[i],
                  selected: current == i,
                  onTap: () {
                    ref.read(tabIndexProvider.notifier).select(i);
                    onTabTap?.call();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  final _TabSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.onForest : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: spec.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.only(top: 7, bottom: 4),
          child: Container(
            decoration: selected
                ? BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(12),
                  )
                : null,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShroomIcon(spec.icon, size: 22, color: color),
                const SizedBox(height: 3),
                Text(
                  spec.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
