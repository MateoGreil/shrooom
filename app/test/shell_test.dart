import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/main.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

void main() {
  testWidgets('le shell affiche 3 onglets et bascule entre eux', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: ShrooomApp()),
    );

    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Champignons'), findsOneWidget);
    expect(find.text('Carte'), findsOneWidget);

    await tester.tap(find.text('Champignons'));
    await tester.pumpAndSettle();
    expect(find.text('Placeholder Mes champignons'), findsOneWidget);

    await tester.tap(find.text('Carte'));
    await tester.pumpAndSettle();
    expect(find.text('Placeholder Carte des spots'), findsOneWidget);

    expect(find.byType(ShroomTabBar), findsOneWidget,
        reason: 'la carte utilise la barre flottante, une seule instance visible');
  });
}
