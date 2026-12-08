import 'package:flutter_test/flutter_test.dart';
import 'package:english_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that basic structure loads.
    expect(find.byType(MyApp), findsOneWidget);
  });
}