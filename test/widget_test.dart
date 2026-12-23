import 'package:flutter_test/flutter_test.dart';
import 'package:hugas/main.dart';

void main() {
  testWidgets('HugasApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const HugasApp(initialConnected: false));

    // Verify initial screen title or text
    expect(find.text('Connect Supabase - Hugas Turn'), findsOneWidget);
  });
}
