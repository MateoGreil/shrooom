import 'package:flutter/material.dart';

import '../../shared/widgets/shroom_tab_bar.dart';

/// Placeholder — remplacé par l'écran « Mes champignons » final.
class FindsScreen extends StatelessWidget {
  const FindsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const Center(child: Text('Placeholder Mes champignons')),
      bottomNavigationBar: const ShroomTabBar(),
    );
  }
}
