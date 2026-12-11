import 'package:flutter/material.dart';

import '../../shared/widgets/shroom_tab_bar.dart';

/// Placeholder — remplacé par la page espèce finale (photos des trouvailles
/// d'une espèce groupées par date). Contrat : `SpeciesScreen(speciesId: ...,
/// speciesName: ...)`.
class SpeciesScreen extends StatelessWidget {
  const SpeciesScreen({
    super.key,
    required this.speciesId,
    required this.speciesName,
  });

  final String speciesId;
  final String speciesName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('Species placeholder — $speciesName')),
      bottomNavigationBar: const ShroomTabBar(),
    );
  }
}
