import 'package:flutter_test/flutter_test.dart';
import 'package:handtalk/services/hand_detector.dart';
import 'dart:ui';

void main() {
  group('HandDetectorService Tests', () {
    late HandDetectorService service;

    setUp(() {
      service = HandDetectorService();
    });

    tearDown(() {
      service.dispose();
    });

    test('Service should initialize', () async {
      await service.initialize();
      expect(service.isReady, isTrue);
    });

    test('isReady should be false before initialization', () {
      expect(service.isReady, isFalse);
    });

    test('Dispose should clean up resources', () {
      service.dispose();
      expect(service.isReady, isFalse);
    });
  });

  group('HandDetectionResult Tests', () {
    test('toNormalizedArray should return array of 63 values', () {
      final landmarks = [
        const Offset(10, 20),
        const Offset(15, 25),
        const Offset(20, 30),
      ];

      final result = HandDetectionResult(
        landmarks: landmarks,
        confidence: 0.9,
        imageSize: const Size(640, 480),
      );

      final normalized = result.toNormalizedArray();
      expect(normalized.length, 63); // 21 landmarks × 3 coordinates
    });

    test('toNormalizedArray should normalize coordinates to 0-1 range', () {
      final landmarks = [
        const Offset(0, 0),
        const Offset(100, 100),
        const Offset(50, 50),
      ];

      final result = HandDetectionResult(
        landmarks: landmarks,
        confidence: 0.9,
        imageSize: const Size(640, 480),
      );

      final normalized = result.toNormalizedArray();

      // All values should be in 0-1 range
      for (final value in normalized) {
        expect(value, greaterThanOrEqualTo(0.0));
        expect(value, lessThanOrEqualTo(1.0));
      }
    });

    test('toNormalizedArray should return zeros for empty landmarks', () {
      final result = HandDetectionResult(
        landmarks: [],
        confidence: 0.0,
        imageSize: const Size(640, 480),
      );

      final normalized = result.toNormalizedArray();
      expect(normalized.length, 63);
      expect(normalized.every((v) => v == 0.0), isTrue);
    });
  });
}
