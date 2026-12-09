import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/welcome_page.dart';

void main() {
  testWidgets('WelcomePage renders YDP badge and CTA', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomePage()));

    expect(find.text('YDP'), findsOneWidget);
    expect(find.text('Үргэлжлүүлэх'), findsOneWidget);
  });
}
