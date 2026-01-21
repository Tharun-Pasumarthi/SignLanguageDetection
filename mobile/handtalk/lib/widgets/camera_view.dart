import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// CameraView displays the live camera feed with optional overlays
class CameraView extends StatelessWidget {
  final CameraController controller;
  final Widget? overlay;
  final VoidCallback? onCameraSwitch;
  final bool showSwitchButton;

  const CameraView({
    super.key,
    required this.controller,
    this.overlay,
    this.onCameraSwitch,
    this.showSwitchButton = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!controller.value.isInitialized) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview with proper aspect ratio
        Center(
          child: AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: CameraPreview(controller),
          ),
        ),

        // Optional overlay (for hand landmarks, bounding boxes, etc.)
        if (overlay != null) overlay!,

        // Camera switch button
        if (showSwitchButton && onCameraSwitch != null)
          Positioned(
            top: 16,
            right: 16,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.black54,
              onPressed: onCameraSwitch,
              child: const Icon(Icons.flip_camera_android, color: Colors.white),
            ),
          ),
      ],
    );
  }
}

/// HandLandmarksOverlay draws hand landmarks on the camera view
class HandLandmarksOverlay extends StatelessWidget {
  final List<Offset>? landmarks;
  final Size imageSize;

  const HandLandmarksOverlay({
    super.key,
    this.landmarks,
    required this.imageSize,
  });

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

    // Hand skeleton connections (MediaPipe hand model - 21 landmarks)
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
      // Palm connections
      [5, 9], [9, 13], [13, 17],
    ];

    for (final connection in connections) {
      final p1 = landmarks![connection[0]];
      final p2 = landmarks![connection[1]];

      canvas.drawLine(
        Offset(p1.dx * scaleX, p1.dy * scaleY),
        Offset(p2.dx * scaleX, p2.dy * scaleY),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HandLandmarksPainter oldDelegate) {
    return oldDelegate.landmarks != landmarks ||
        oldDelegate.imageSize != imageSize;
  }
}

/// Confidence bar widget
class ConfidenceBar extends StatelessWidget {
  final double confidence;
  final String label;

  const ConfidenceBar({
    super.key,
    required this.confidence,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (confidence * 100).toInt();
    final color = confidence > 0.8
        ? Colors.green
        : confidence > 0.5
            ? Colors.orange
            : Colors.red;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '$percentage%',
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: confidence,
              backgroundColor: Colors.grey[800],
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hold progress indicator
class HoldProgressIndicator extends StatelessWidget {
  final double progress;
  final bool isHolding;

  const HoldProgressIndicator({
    super.key,
    required this.progress,
    required this.isHolding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: const BoxDecoration(
        color: Colors.black54,
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 70,
            height: 70,
            child: CircularProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[800],
              valueColor: AlwaysStoppedAnimation<Color>(
                isHolding ? Colors.blue : Colors.grey,
              ),
              strokeWidth: 6,
            ),
          ),
          Icon(
            isHolding ? Icons.timer : Icons.timer_outlined,
            color: Colors.white,
            size: 32,
          ),
        ],
      ),
    );
  }
}
