import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../utils/hand_detector.dart';
import '../services/ml_service.dart';

/// CameraProvider manages camera lifecycle and processes frames for gesture detection
class CameraProvider extends ChangeNotifier {
  CameraController? _controller;
  HandDetector? _handDetector;
  MLService? _mlService;

  bool _isInitialized = false;
  bool _isProcessing = false;
  String? _currentGesture;
  double _currentConfidence = 0.0;
  List<double>? _currentLandmarks;

  // Getters
  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;
  bool get isProcessing => _isProcessing;
  String? get currentGesture => _currentGesture;
  double get currentConfidence => _currentConfidence;
  List<double>? get currentLandmarks => _currentLandmarks;

  /// Initialize camera and ML models
  Future<void> initialize({
    CameraDescription? camera,
    required HandDetector handDetector,
    required MLService mlService,
  }) async {
    _handDetector = handDetector;
    _mlService = mlService;

    // Get available cameras
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw Exception('No cameras available');
    }

    // Use specified camera or default to first one (usually front camera)
    final selectedCamera = camera ?? cameras.first;

    // Initialize camera controller
    _controller = CameraController(
      selectedCamera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await _controller!.initialize();

    // Start image stream for gesture detection
    _controller!.startImageStream(_processImage);

    _isInitialized = true;
    notifyListeners();
  }

  /// Process camera frame for gesture detection
  Future<void> _processImage(CameraImage image) async {
    if (_isProcessing || _handDetector == null || _mlService == null) {
      return;
    }

    _isProcessing = true;

    try {
      // Detect hand landmarks
      final landmarks = await _handDetector!.detectHand(image);

      if (landmarks != null && landmarks.length == 63) {
        _currentLandmarks = landmarks;

        // Predict gesture
        final prediction = await _mlService!.predict(landmarks);

        if (prediction != null) {
          _currentGesture = prediction['className'];
          _currentConfidence = prediction['confidence'];
          notifyListeners();
        }
      }
    } catch (e) {
      print('Error processing image: $e');
    } finally {
      _isProcessing = false;
    }
  }

  /// Switch between front and back camera
  Future<void> switchCamera() async {
    if (!_isInitialized || _controller == null) return;

    final cameras = await availableCameras();
    if (cameras.length < 2) return;

    // Find the other camera
    final currentDescription = _controller!.description;
    final newCamera = cameras.firstWhere(
      (camera) => camera.lensDirection != currentDescription.lensDirection,
      orElse: () => cameras.first,
    );

    // Dispose current controller
    await _controller!.dispose();

    // Reinitialize with new camera
    await initialize(
      camera: newCamera,
      handDetector: _handDetector!,
      mlService: _mlService!,
    );
  }

  /// Pause gesture detection
  void pauseDetection() {
    if (_controller != null && _controller!.value.isStreamingImages) {
      _controller!.stopImageStream();
    }
  }

  /// Resume gesture detection
  void resumeDetection() {
    if (_controller != null && !_controller!.value.isStreamingImages) {
      _controller!.startImageStream(_processImage);
    }
  }

  /// Reset current gesture
  void resetGesture() {
    _currentGesture = null;
    _currentConfidence = 0.0;
    _currentLandmarks = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _handDetector?.dispose();
    super.dispose();
  }
}
