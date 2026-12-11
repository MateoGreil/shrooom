import 'package:flutter/material.dart';

/// Placeholder — remplacé par le parcours d'enregistrement final
/// (photo → espèce → lieu), plein écran, fermable.
class RecordFlowScreen extends StatelessWidget {
  const RecordFlowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enregistrer une trouvaille')),
      body: const Center(child: Text('Parcours')),
    );
  }
}
