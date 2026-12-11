import 'package:flutter/material.dart';

import '../../shared/widgets/shroom_tab_bar.dart';

/// Placeholder — remplacé par l'écran Accueil final.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const Center(child: Text('Placeholder Accueil')),
      bottomNavigationBar: const ShroomTabBar(),
    );
  }
}
