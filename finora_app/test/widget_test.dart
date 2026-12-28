import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finora/app/finora_app.dart';

void main() {
  testWidgets('FINORA app boots cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: FinoraApp(),
      ),
    );
    expect(find.byType(FinoraApp), findsOneWidget);
  });
}
