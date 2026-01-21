import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// CameraView displays the live camera feed with optional overlays
class CameraView extends StatelessWidget {
  final CameraController controller;
  final Widget? overlay;

  const CameraView({
    Key? key,
    required this.controller,
    this.overlay,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview
        AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: CameraPreview(controller),
        ),

        // Optional overlay (for hand landmarks, bounding boxes, etc.)
        if (overlay != null) overlay!,
      ],
    );
  }
}

/// HandLandmarksOverlay draws hand landmarks on the camera view
class HandLandmarksOverlay extends StatelessWidget {
  final List<Offset>? landmarks;
  final Size imageSize;

  const HandLandmarksOverlay({
    Key? key,
    this.landmarks,
    required this.imageSize,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _HandLandmarksPainter(
        landmarks: landmarks,
        imageSize: imageSize,
      ),
    );
  }
}

class _HandLandmarksPainter extends CustomPainter {
  final List<Offset>? landmarks;
  final Size imageSize;

  _HandLandmarksPainter({
    this.landmarks,
    required this.imageSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks == null || landmarks!.isEmpty) return;

    final paint = Paint()
      ..color = Colors.green
      ..strokeWidth = 2.0
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = Colors.green.withOpacity(0.5)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Scale factor to convert from image coordinates to widget coordinates
    final scaleX = size.width / imageSize.width;
    final scaleY = size.height / imageSize.height;

    // Draw connections between landmarks (hand skeleton)
    _drawHandConnections(canvas, scaleX, scaleY, linePaint);

    // Draw landmark points
    for (final landmark in landmarks!) {
      final x = landmark.dx * scaleX;
      final y = landmark.dy * scaleY;
      canvas.drawCircle(Offset(x, y), 4, paint);
    }
  }

  void _drawHandConnections(
      Canvas canvas, double scaleX, double scaleY, Paint paint) {
    if (landmarks == null || landmarks!.length < 21) return;

    // Hand skeleton connections (MediaPipe hand model)
    const connections = [
      // Thumb
      [0, 1], [1, 2], [2, 3], [3, 4],
      // Index finger
      [0, 5], [5, 6], [6, 7], [7, 8],
      // Middle finger
      [0, 9], [9, 10], [10, 11], [11, 12],
      // Ring finger
      [0, 13], [13, 14], [14, 15], [15, 16],
      // Pinky
      [0, 17], [17, 18], [18, 19], [19, 20],
      // Palm
      [5, 9], [9, 13], [13, 17],
    ];

    for (final connection in connections) {
      final start = landmarks![connection[0]];
      final end = landmarks![connection[1]];

      canvas.drawLine(
        Offset(start.dx * scaleX, start.dy * scaleY),
        Offset(end.dx * scaleX, end.dy * scaleY),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HandLandmarksPainter oldDelegate) {
    return landmarks != oldDelegate.landmarks;
  }
}
