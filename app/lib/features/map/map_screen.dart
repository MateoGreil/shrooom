import 'package:flutter/material.dart';

import '../../shared/widgets/shroom_tab_bar.dart';

/// Placeholder — remplacé par l'écran Carte des spots final.
/// La barre d'onglets y est flottante sur la carte.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Center(child: Text('Placeholder Carte des spots')),
          const Positioned(left: 0, right: 0, bottom: 0, child: ShroomTabBar()),
        ],
      ),
    );
  }
}
