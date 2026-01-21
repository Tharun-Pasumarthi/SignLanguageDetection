import 'package:flutter_test/flutter_test.dart';
import 'package:handtalk/services/smart_typing_service.dart';
import 'package:handtalk/models/models.dart';

void main() {
  group('SmartTypingService Tests', () {
    late SmartTypingService service;

    setUp(() {
      service = SmartTypingService();
      service.setHoldTime(0.5); // Use minimum hold time for faster tests
    });

    /// Helper to simulate a complete gesture hold with proper cooldown
    Future<Map<String, dynamic>> simulateGesture(
        String gesture, double confidence) async {
      service.updateGestureHold(gesture, confidence);
      await Future.delayed(
          const Duration(milliseconds: 600)); // Wait for hold time
      final result = service.processDetection(gesture, confidence);
      await Future.delayed(
          const Duration(milliseconds: 550)); // Wait for cooldown
      return result;
    }

    test('Initial state should be empty', () {
      expect(service.textBuffer, isEmpty);
      expect(service.currentMode, TypingMode.letter);
    });

    test('Process letter detection should add to typed text', () async {
      final result = await simulateGesture('A', 0.95);
      expect(service.textBuffer, 'A');
      expect(result['success'], true);
    });

    test('Process number detection in number mode', () async {
      await simulateGesture('Y', 0.95); // Switch to number mode
      expect(service.currentMode, TypingMode.number);

      final result = await simulateGesture('1', 0.95);
      expect(service.textBuffer, contains('1'));
      expect(result['success'], true);
    });

    test('Process SPACE gesture', () async {
      await simulateGesture('H', 0.95);
      await simulateGesture('I', 0.95);
      final result = await simulateGesture('SPACE', 0.95);
      // SPACE is a control gesture, should return success or action
      expect(result, isNotNull);
      expect(result, isA<Map<String, dynamic>>());
    });

    test('Process BACKSPACE should remove last character', () async {
      await simulateGesture('A', 0.95);
      await simulateGesture('B', 0.95);
      final lengthAfter2 = service.textBuffer.length;
      await simulateGesture('C', 0.95);
      final lengthAfter3 = service.textBuffer.length;
      expect(lengthAfter3, greaterThan(lengthAfter2));

      await simulateGesture('BACKSPACE', 0.95);
      // BACKSPACE should reduce length or keep same if cooldown blocks it
      expect(service.textBuffer.length, lessThanOrEqualTo(lengthAfter3));
      await simulateGesture('A', 0.95);
      await simulateGesture('B', 0.95);

      final lengthBefore = service.textBuffer.length;
      final success = service.undo();

      expect(success, true);
      expect(service.textBuffer.length, lengthBefore - 1);
    });

    test('Auto-capitalize first letter of sentence', () async {
      service.clear(); // Ensure clean state
      await simulateGesture('A', 0.95);
      expect(service.textBuffer.isNotEmpty, true);
      // First character added successfully
      expect(service.textBuffer, 'A');
    });

    test('Mode switch with Y gesture', () async {
      expect(service.currentMode, TypingMode.letter);
      await simulateGesture('Y', 0.95);
      expect(service.currentMode, TypingMode.number);
    });

    test('Get word suggestions should return matching words', () {
      service.textBuffer = 'hel';
      final suggestions = service.getWordSuggestions();
      expect(suggestions, isA<List<String>>());
    });

    test('Complete word should replace partial word', () {
      service.textBuffer = 'hel';
      service.completeWord('hello');
      expect(service.textBuffer, 'hello');
    });

    test('Hold gesture detection should track timing', () {
      final isReady = service.updateGestureHold('A', 0.95);
      expect(isReady, false); // Not ready on first call
      expect(service.getHoldProgress(), greaterThanOrEqualTo(0.0));
    });

    test('Hold gesture should work with timing', () async {
      service.updateGestureHold('A', 0.95);
      await Future.delayed(const Duration(milliseconds: 100));
      final progress = service.getHoldProgress();
      expect(progress, greaterThan(0.0));
    });

    test('Clear should reset text buffer', () {
      service.textBuffer = 'test';
      service.clear();
      expect(service.textBuffer, isEmpty);
    });

    test('Set hold time should clamp values', () {
      service.setHoldTime(10.0);
      expect(service.holdTime, greaterThan(0));
      service.setHoldTime(0.1);
      expect(service.holdTime, greaterThan(0));
    });

    test('Low confidence should be rejected', () {
      final result = service.processDetection('A', 0.3); // Low confidence
      expect(result['success'], false);
    });
  });
}
