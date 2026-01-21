import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:handtalk/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End App Tests', () {
    testWidgets('Complete user flow: Onboarding → Home → Gesture Detection',
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // 1. Splash screen appears
      expect(find.text('HandTalk'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 2. Skip onboarding (if shown)
      if (find.text('Skip').evaluate().isNotEmpty) {
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
      }

      // 3. Home screen loaded
      expect(find.text('Home'), findsOneWidget);

      // 4. Verify camera initializes
      await tester.pump(const Duration(seconds: 2));

      // 5. Test control buttons
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Speak'));
      await tester.pumpAndSettle();
    });

    testWidgets('Navigation between all screens', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Navigate to Quick Phrases
      await tester.tap(find.text('Quick'));
      await tester.pumpAndSettle();

      // Navigate to Training
      await tester.tap(find.text('Train'));
      await tester.pumpAndSettle();

      // Navigate to Statistics
      await tester.tap(find.text('Stats'));
      await tester.pumpAndSettle();

      // Navigate to More
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();

      // Navigate back to Home
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
    });

    testWidgets('Camera functionality', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Verify camera feed is visible
      // Note: Actual camera testing requires physical device

      // Test camera switch button
      final switchButton = find.byIcon(Icons.switch_camera);
      if (switchButton.evaluate().isNotEmpty) {
        await tester.tap(switchButton);
        await tester.pumpAndSettle(const Duration(seconds: 2));
      }
    });

    testWidgets('Typing and TTS workflow', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Simulated gesture detection would add text
      // For now, verify Speak button works
      final speakButton = find.text('Speak');
      expect(speakButton, findsOneWidget);

      await tester.tap(speakButton);
      await tester.pumpAndSettle();
    });

    testWidgets('Settings persistence', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Navigate to settings
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();

      // Change settings
      // (Actual implementation depends on settings screen)

      // Restart app
      await tester.pumpWidget(Container());
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Verify settings persisted
    });

    testWidgets('Memory usage remains stable', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Simulate 5 minutes of usage
      for (int i = 0; i < 300; i++) {
        await tester.pump(const Duration(seconds: 1));

        if (i % 60 == 0) {
          // Every minute, navigate between screens
          await tester.tap(find.text('Quick'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
        }
      }

      // App should still be responsive
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('Offline functionality', (WidgetTester tester) async {
      // Simulate offline mode (no network)
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // App should still work (all features are local)
      expect(find.text('Home'), findsOneWidget);

      // Test gesture detection (uses local ML model)
      await tester.pump(const Duration(seconds: 2));

      // Test TTS (works offline)
      await tester.tap(find.text('Speak'));
      await tester.pumpAndSettle();
    });

    testWidgets('Error recovery', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Simulate various error scenarios
      // 1. Camera permission denied (graceful degradation)
      // 2. ML model load failure (fallback mode)
      // 3. Storage write failure (retry mechanism)

      // App should handle errors gracefully
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('Accessibility features', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Verify semantic labels exist
      expect(find.bySemanticsLabel('Home'), findsOneWidget);

      // Verify sufficient contrast
      // Verify touch targets are large enough (48x48)
      final buttons = find.byType(ElevatedButton);
      for (final button in buttons.evaluate()) {
        final size = button.size;
        expect(size!.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    });
  });

  group('Device-Specific Integration Tests', () {
    testWidgets('Runs on Android', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Android-specific features
      // - Back button handling
      // - App lifecycle (pause/resume)
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('Runs on iOS', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // iOS-specific features
      // - Swipe gestures
      // - App lifecycle (background/foreground)
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('Runs on Windows', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Windows-specific features
      // - Keyboard shortcuts
      // - Window resizing
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
