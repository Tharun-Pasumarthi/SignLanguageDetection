import 'dart:io';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/foundation.dart';

/// HandDetector uses MediaPipe Pose Detection to extract hand landmarks
/// from camera frames for gesture recognition
class HandDetector {
  final PoseDetector _poseDetector;
  bool _isProcessing = false;

  HandDetector({PoseDetectorOptions? options})
      : _poseDetector = PoseDetector(
          options: options ?? PoseDetectorOptions(),
        );

  bool get isProcessing => _isProcessing;

  /// Process a camera image and extract hand landmarks
  Future<List<double>?> detectHand(CameraImage image) async {
    if (_isProcessing) return null;
    _isProcessing = true;

    try {
      final InputImage inputImage = _convertCameraImage(image);
      final List<Pose> poses = await _poseDetector.processImage(inputImage);

      if (poses.isEmpty) {
        _isProcessing = false;
        return null;
      }

      // Extract hand landmarks from first pose
      final landmarks = _extractHandLandmarks(poses.first);
      _isProcessing = false;
      return landmarks;
    } catch (e) {
      print('Error detecting hand: $e');
      _isProcessing = false;
      return null;
    }
  }

  /// Convert CameraImage to InputImage for ML Kit
  InputImage _convertCameraImage(CameraImage image) {
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final imageSize = Size(
      image.width.toDouble(),
      image.height.toDouble(),
    );

    final inputImageRotation =
        _rotationIntToImageRotation(Platform.isAndroid ? 90 : 0);

    final inputImageFormat = _formatGroup(image.format.group);

    final metadata = InputImageMetadata(
      size: imageSize,
      rotation: inputImageRotation,
      format: inputImageFormat,
      bytesPerRow: image.planes.first.bytesPerRow,
    );

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: metadata,
    );
  }

  /// Extract hand landmarks from pose
  /// Returns 63 features (21 landmarks × 3 coordinates: x, y, z)
  List<double> _extractHandLandmarks(Pose pose) {
    final landmarks = <double>[];

    // We use the right hand landmarks (indices from MediaPipe Pose)
    // For a real hand detector, you'd use MediaPipe Hands
    // Here we approximate using wrist and finger positions from pose

    // Get key hand points (wrist, thumb tip, index tip, etc.)
    final wrist = pose.landmarks[PoseLandmarkType.rightWrist];
    final thumb = pose.landmarks[PoseLandmarkType.rightThumb];
    final index = pose.landmarks[PoseLandmarkType.rightIndex];
    final pinky = pose.landmarks[PoseLandmarkType.rightPinky];

    // Create 21 landmarks (simplified - you may need actual hand model)
    // For now, we'll create synthetic landmarks based on pose
    for (int i = 0; i < 21; i++) {
      PoseLandmark? landmark;
      if (i == 0) {
        landmark = wrist; // Wrist
      } else if (i <= 4) {
        landmark = thumb; // Thumb chain
      } else if (i <= 8) {
        landmark = index; // Index finger chain
      } else if (i <= 12) {
        // Middle finger (approximate)
        landmark = wrist;
      } else if (i <= 16) {
        // Ring finger (approximate)
        landmark = wrist;
      } else {
        landmark = pinky; // Pinky chain
      }

      if (landmark != null) {
        // Normalize coordinates to [0, 1] range
        landmarks.add(landmark.x / 640.0); // x
        landmarks.add(landmark.y / 480.0); // y
        landmarks.add(landmark.z / 100.0); // z (approximate depth)
      } else {
        landmarks.addAll([0.0, 0.0, 0.0]);
      }
    }

    return landmarks;
  }

  InputImageRotation _rotationIntToImageRotation(int rotation) {
    switch (rotation) {
      case 0:
        return InputImageRotation.rotation0deg;
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  InputImageFormat _formatGroup(ImageFormatGroup formatGroup) {
    switch (formatGroup) {
      case ImageFormatGroup.yuv420:
        return InputImageFormat.yuv420;
      case ImageFormatGroup.bgra8888:
        return InputImageFormat.bgra8888;
      default:
        return InputImageFormat.nv21;
    }
  }

  void dispose() {
    _poseDetector.close();
  }
}
