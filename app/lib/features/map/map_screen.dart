import 'package:flutter/material.dart';

import '../../shared/widgets/shroom_tab_bar.dart';

/// Placeholder — remplacé par l'écran Carte des spots final.
/// Contrat : `MapScreen({String? speciesFilter})` — speciesFilter non null =
/// carte filtrée sur une espèce (variante planche 05), sinon carte globale (11).
/// La barre d'onglets y est flottante sur la carte.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key, this.speciesFilter});

  final String? speciesFilter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Center(
            child: Text(
              speciesFilter == null
                  ? 'Map placeholder'
                  : 'Map placeholder — $speciesFilter',
            ),
          ),
          const Positioned(left: 0, right: 0, bottom: 0, child: ShroomTabBar()),
        ],
      ),
    );
  }
}
