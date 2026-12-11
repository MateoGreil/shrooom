import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/finds/finds_screen.dart';
import '../features/home/home_screen.dart';
import '../features/map/map_screen.dart';
import '../shared/widgets/shroom_tab_bar.dart';

/// Coquille principale : les 3 onglets (Accueil, Champignons, Carte)
/// restent vivants dans un IndexedStack ; la barre d'onglets est rendue
/// par chaque écran (ancrée ou flottante) via [ShroomTabBar].
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tabIndexProvider);
    return IndexedStack(
      index: index,
      children: const [
        HomeScreen(),
        FindsScreen(),
        MapScreen(),
      ],
    );
  }
}
