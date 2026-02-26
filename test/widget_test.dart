// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:sliot_mobile/main.dart';

void main() {
  testWidgets('login screen renders key fields', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartWasteDriverApp());

    expect(find.text('Smart Waste Management System'), findsAtLeastNWidgets(1));
    expect(find.text('Driver Login'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Driver Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });
}
