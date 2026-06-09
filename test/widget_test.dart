// Basic Flutter widget test for Sakeena app.

import 'package:flutter_test/flutter_test.dart';
import 'package:sakeena/main.dart';

void main() {
  testWidgets('Sakeena app builds successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SakeenaApp());

    // Verify the app title is displayed
    expect(find.text('سكينة'), findsOneWidget);
  });
}
