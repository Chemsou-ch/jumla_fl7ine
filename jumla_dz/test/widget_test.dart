import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:b2b_app_/main.dart';

void main() {
  testWidgets('Welcome screen renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const JumlaApp());

    // Verify branding text is displayed
    expect(find.text('Jumla'), findsOneWidget);
    expect(find.text('B2B Wholesale Platform'), findsOneWidget);

    // Verify feature rows are displayed
    expect(find.text('Direct Wholesale Access'), findsOneWidget);
    expect(find.text('Real Wholesale Prices'), findsOneWidget);
    expect(find.text('Trackable Deliveries'), findsOneWidget);

    // Verify CTA button exists
    expect(find.text('Get Started'), findsOneWidget);

    // Verify sign-in link exists
    expect(find.text('Sign In'), findsOneWidget);
  });
}
