import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/main.dart';
import 'package:shrooom/shared/widgets/shroom_tab_bar.dart';

void main() {
  testWidgets('le shell affiche 3 onglets et bascule entre eux', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: ShrooomApp()),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Mushrooms'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);

    await tester.tap(find.text('Mushrooms'));
    await tester.pumpAndSettle();
    expect(find.text('Mushrooms placeholder'), findsOneWidget);

    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(find.text('Map placeholder'), findsOneWidget);

    expect(find.byType(ShroomTabBar), findsOneWidget,
        reason: 'la carte utilise la barre flottante, une seule instance visible');
  });
}
