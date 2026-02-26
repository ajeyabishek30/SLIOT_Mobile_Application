// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:sliot_mobile/main.dart';

void main() {
  testWidgets('opening page loads and navigates to dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartWasteApp());

    expect(find.text('Smart Waste Management System'), findsAtLeastNWidgets(1));
    expect(find.text('Open Dashboard'), findsOneWidget);

    await tester.tap(find.text('Open Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Smart Waste Route Dashboard'), findsOneWidget);
    expect(find.text('Medium'), findsAtLeastNWidgets(1));
    expect(find.text('High'), findsAtLeastNWidgets(1));
    expect(find.text('Full'), findsAtLeastNWidgets(1));
  });
}
