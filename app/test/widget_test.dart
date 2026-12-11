import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/main.dart';

void main() {
  testWidgets('Shrooom se construit avec le thème', (tester) async {
    await tester.pumpWidget(const ShrooomApp());
    expect(find.text('Shrooom'), findsOneWidget);
  });
}
