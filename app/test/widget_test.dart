import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/main.dart';

void main() {
  testWidgets('Shrooom builds with its theme', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ShrooomApp()));
    expect(find.text('Home'), findsOneWidget);
  });
}
