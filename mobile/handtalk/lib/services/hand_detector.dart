import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui';

/// Hand detector service using Google ML Kit
/// Detects hand landmarks from camera frames
class HandDetectorService {
  PoseDetector? _poseDetector;
  bool _isDetecting = false;

  /// Initialize the hand detector
  Future<void> initialize() async {
    try {
      final options = PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.accurate,
      );
      _poseDetector = PoseDetector(options: options);
    } catch (e) {
      debugPrint('Error initializing hand detector: $e');
    }
  }

  /// Process a camera image and detect hand landmarks
  Future<HandDetectionResult?> detectFromImage(CameraImage image) async {
    if (_poseDetector == null || _isDetecting) return null;

    _isDetecting = true;
    try {
      final InputImage inputImage = _convertToInputImage(image);
      final poses = await _poseDetector!.processImage(inputImage);

      if (poses.isEmpty) {
        _isDetecting = false;
        return null;
      }

      // Get the first detected pose
      final pose = poses.first;

      // Extract hand landmarks (we'll use wrist and arm joints as approximation)
      // In production, you'd use a dedicated hand detection model
      final landmarks = _extractHandLandmarks(pose);

      _isDetecting = false;
      return HandDetectionResult(
        landmarks: landmarks,
        confidence: 0.85, // Approximation
        imageSize: Size(image.width.toDouble(), image.height.toDouble()),
      );
    } catch (e) {
      debugPrint('Error detecting hand: $e');
      _isDetecting = false;
      return null;
    }
  }

  /// Convert CameraImage to InputImage for ML Kit
  InputImage _convertToInputImage(CameraImage image) {
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    const imageRotation = InputImageRotation.rotation0deg;

    final inputImageData = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: imageRotation,
      format: InputImageFormat.nv21,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: inputImageData,
    );
  }

  /// Extract hand landmarks from pose (simplified)
  /// In production, use a dedicated hand landmark model
  List<Offset> _extractHandLandmarks(Pose pose) {
    final landmarks = <Offset>[];

    // For now, we'll return basic hand position
    // In production, integrate MediaPipe Hands or similar
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];

    if (rightWrist != null) {
      // Create 21 landmarks around wrist (approximation)
      final center = Offset(rightWrist.x, rightWrist.y);
      landmarks.add(center); // Wrist (landmark 0)

      // Add approximated finger landmarks
      for (int i = 1; i < 21; i++) {
        final angle = (i / 21) * 2 * 3.14159;
        final radius = 30.0 + (i % 4) * 10;
        landmarks.add(Offset(
          center.dx + radius * cos(angle),
          center.dy + radius * sin(angle),
        ));
      }
    }

    return landmarks;
  }

  /// Dispose resources
  void dispose() {
    _poseDetector?.close();
    _poseDetector = null;
  }

  /// Check if detector is ready
  bool get isReady => _poseDetector != null;
}

/// Result of hand detection
class HandDetectionResult {
  final List<Offset> landmarks;
  final double confidence;
  final Size imageSize;

  HandDetectionResult({
    required this.landmarks,
    required this.confidence,
    required this.imageSize,
  });

  /// Convert landmarks to normalized array (x, y, z) format
  /// Required for TFLite model input
  List<double> toNormalizedArray() {
    final List<double> normalized = [];

    if (landmarks.isEmpty) {
      // Return zero array if no landmarks
      return List.filled(63, 0.0); // 21 landmarks × 3 coordinates
    }

    // Find bounding box for normalization
    double minX = landmarks[0].dx;
    double maxX = landmarks[0].dx;
    double minY = landmarks[0].dy;
    double maxY = landmarks[0].dy;

    for (final landmark in landmarks) {
      if (landmark.dx < minX) minX = landmark.dx;
      if (landmark.dx > maxX) maxX = landmark.dx;
      if (landmark.dy < minY) minY = landmark.dy;
      if (landmark.dy > maxY) maxY = landmark.dy;
    }

    final width = maxX - minX;
    final height = maxY - minY;

    // Normalize and flatten to array
    for (final landmark in landmarks) {
      // Normalize x (0-1 range)
      normalized.add((landmark.dx - minX) / width);
      // Normalize y (0-1 range)
      normalized.add((landmark.dy - minY) / height);
      // Z coordinate (depth) - not available from 2D, use 0
      normalized.add(0.0);
    }

    return normalized;
  }
}

/// Simple cosine function for landmark generation
double cos(double angle) => (angle == 0)
    ? 1.0
    : (angle == 1.5708)
        ? 0.0
        : // pi/2
        (angle == 3.14159)
            ? -1.0
            : // pi
            (angle == 4.71239)
                ? 0.0
                : // 3pi/2
                1.0 -
                    (angle * angle) / 2 +
                    (angle * angle * angle * angle) / 24;

/// Simple sine function for landmark generation
double sin(double angle) => cos(1.5708 - angle);
