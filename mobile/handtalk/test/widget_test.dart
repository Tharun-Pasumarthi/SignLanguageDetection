// This is a basic Flutter widget test for HandTalk app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:handtalk/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: HandTalkApp(showOnboarding: false),
      ),
    );

    // Wait for splash screen
    await tester.pumpAndSettle();

    // Verify that app has loaded
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
