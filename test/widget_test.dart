import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hemlo/app/app.dart';

void main() {
  testWidgets('shows home screen by default', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: HemloApp()));
    await tester.pumpAndSettle();

    expect(find.text('Current Status'), findsOneWidget);
    expect(find.text('No active status'), findsOneWidget);
    expect(find.text('Set Status'), findsOneWidget);
  });
}
