import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:camera/camera.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import '../widgets/camera_view.dart';
import '../services/ml_service.dart';
import '../services/smart_typing_service.dart';
import '../services/tts_service.dart';
import '../services/storage_service.dart';
import '../models/models.dart';
import '../utils/constants.dart';
import 'dart:async';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  // Camera & Detection
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  int _currentCameraIndex = 0;
  bool _isCameraInitialized = false;
  bool _isDetecting = false;

  // ML Services
  final MLService _mlService = MLService();
  final SmartTypingService _typingService = SmartTypingService();
  final TTSService _ttsService = TTSService();
  final StorageService _storageService = StorageService();
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.accurate,
    ),
  );

  // State
  String _detectedGesture = '';
  double _confidence = 0.0;
  String _typedText = '';
  List<String> _wordSuggestions = [];
  Timer? _holdTimer;
  bool _isHolding = false;
  double _holdProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _poseDetector.close();
    _holdTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    // Initialize ML model
    await _mlService.initialize();
    await _ttsService.initialize();
    await _storageService.initialize();

    // Initialize camera
    _cameras = await availableCameras();
    if (_cameras != null && _cameras!.isNotEmpty) {
      await _initializeCamera(_currentCameraIndex);
    }

    setState(() {});
  }

  Future<void> _initializeCamera(int cameraIndex) async {
    if (_cameras == null || _cameras!.isEmpty) return;

    // Dispose previous controller
    await _cameraController?.dispose();

    // Create new controller
    _cameraController = CameraController(
      _cameras![cameraIndex],
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    try {
      await _cameraController!.initialize();
      _cameraController!.startImageStream(_processCameraImage);

      setState(() {
        _isCameraInitialized = true;
      });
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2) return;

    _currentCameraIndex = (_currentCameraIndex + 1) % _cameras!.length;
    await _initializeCamera(_currentCameraIndex);
  }

  void _processCameraImage(CameraImage image) async {
    if (_isDetecting) return;
    _isDetecting = true;

    try {
      // Convert camera image to InputImage for ML Kit
      final inputImage = _convertToInputImage(image);
      if (inputImage == null) {
        _isDetecting = false;
        return;
      }

      // Detect hand pose
      final poses = await _poseDetector.processImage(inputImage);

      if (poses.isNotEmpty) {
        final pose = poses.first;
        final landmarks = _extractHandLandmarks(pose);

        if (landmarks != null && landmarks.length == 63) {
          // Predict gesture using ML model
          final prediction = await _mlService.predict(landmarks);

          if (prediction != null) {
            final gesture = prediction['className'] as String;
            final confidence = prediction['confidence'] as double;

            if (confidence > 0.5) {
              // Lower threshold since landmarks are limited
              print(
                  'Detected: $gesture (${(confidence * 100).toStringAsFixed(1)}%)');

              setState(() {
                _detectedGesture = gesture;
                _confidence = confidence;
              });

              // Update hold timer with both gesture and confidence
              _updateHoldDetection(gesture, confidence);
            }
          }
        }
      }
    } catch (e) {
      print('Error processing image: $e');
    }

    _isDetecting = false;
  }

  InputImage? _convertToInputImage(CameraImage image) {
    try {
      final camera = _cameras![_currentCameraIndex];

      // Convert sensor orientation to InputImageRotation
      final sensorOrientation = camera.sensorOrientation;
      final InputImageRotation rotation;

      switch (sensorOrientation) {
        case 0:
          rotation = InputImageRotation.rotation0deg;
          break;
        case 90:
          rotation = InputImageRotation.rotation90deg;
          break;
        case 180:
          rotation = InputImageRotation.rotation180deg;
          break;
        case 270:
          rotation = InputImageRotation.rotation270deg;
          break;
        default:
          rotation = InputImageRotation.rotation0deg;
      }

      final format = InputImageFormatValue.fromRawValue(image.format.raw);
      if (format == null) {
        print('Unknown image format: ${image.format.raw}');
        return null;
      }

      return InputImage.fromBytes(
        bytes: image.planes.first.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    } catch (e) {
      print('Error converting image: $e');
      return null;
    }
  }

  List<double>? _extractHandLandmarks(Pose pose) {
    // Extract hand landmarks (21 points × 3 coordinates = 63 features)
    // ML Kit Pose only has 4 hand points per hand, so we'll use them and pad zeros
    final landmarks = <double>[];

    // Available hand landmarks in ML Kit Pose Detection
    final rightHandLandmarks = [
      PoseLandmarkType.rightWrist,
      PoseLandmarkType.rightThumb,
      PoseLandmarkType.rightIndex,
      PoseLandmarkType.rightPinky,
    ];

    final leftHandLandmarks = [
      PoseLandmarkType.leftWrist,
      PoseLandmarkType.leftThumb,
      PoseLandmarkType.leftIndex,
      PoseLandmarkType.leftPinky,
    ];

    // Check which hand has better visibility
    int rightHandValid = 0;
    int leftHandValid = 0;

    for (final type in rightHandLandmarks) {
      final landmark = pose.landmarks[type];
      if (landmark != null && landmark.likelihood > 0.3) {
        rightHandValid++;
      }
    }

    for (final type in leftHandLandmarks) {
      final landmark = pose.landmarks[type];
      if (landmark != null && landmark.likelihood > 0.3) {
        leftHandValid++;
      }
    }

    // Use the hand with better visibility
    final handLandmarks = rightHandValid >= leftHandValid
        ? rightHandLandmarks
        : leftHandLandmarks;

    // Extract available landmarks (4 landmarks × 3 coords = 12 values)
    int validCount = 0;
    for (final type in handLandmarks) {
      final landmark = pose.landmarks[type];
      if (landmark != null) {
        landmarks.add(landmark.x);
        landmarks.add(landmark.y);
        landmarks.add(landmark.z);
        validCount++;
      } else {
        landmarks.add(0.0);
        landmarks.add(0.0);
        landmarks.add(0.0);
      }
    }

    // Pad remaining to reach 63 (21 landmarks × 3)
    while (landmarks.length < 63) {
      landmarks.add(0.0);
    }

    // Only return if we have at least 3 valid landmarks (wrist + 2 fingers minimum)
    return validCount >= 3 ? landmarks : null;
  }

  void _updateHoldDetection(String gesture, double confidence) {
    _holdTimer?.cancel();
    _isHolding = true;

    // Update typing service with both gesture and confidence
    final isReady = _typingService.updateGestureHold(gesture, confidence);

    // Get hold progress
    final progress = _typingService.getHoldProgress();

    setState(() {
      _holdProgress = progress;
    });

    // Process gesture if ready
    if (isReady) {
      _processGesture(gesture, confidence);
      _isHolding = false;
    }
  }

  void _processGesture(String gesture, double confidence) {
    // Process the gesture
    _typingService.processDetection(gesture, confidence);

    setState(() {
      _typedText = _typingService.textBuffer;
      _wordSuggestions = _typingService.getWordSuggestions();
    });

    // Save to history
    _storageService.saveHistory([
      HistoryEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: _typedText,
        gestureCount: 0,
        timestamp: DateTime.now(),
      ),
    ]);
  }

  void _speakText() async {
    final text = _typingService.textBuffer;
    if (text.isNotEmpty) {
      await _ttsService.speak(text);
    }
  }

  void _clearText() {
    setState(() {
      _typingService.clear();
      _typedText = '';
      _wordSuggestions = [];
    });
  }

  void _undoLast() {
    if (_typingService.undo()) {
      setState(() {
        _typedText = _typingService.textBuffer;
        _wordSuggestions = _typingService.getWordSuggestions();
      });
    }
  }

  void _selectSuggestion(String word) {
    _typingService.completeWord(word);
    setState(() {
      _typedText = _typingService.textBuffer;
      _wordSuggestions = [];
    });
  }

  Widget _buildGestureOverlay() {
    return Stack(
      children: [
        // Confidence bar
        if (_detectedGesture.isNotEmpty)
          Positioned(
            top: 60,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _detectedGesture,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 120,
                    child: LinearProgressIndicator(
                      value: _confidence,
                      backgroundColor: Colors.grey[800],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _confidence > 0.8 ? Colors.green : Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Hold progress indicator
        if (_isHolding)
          Positioned(
            top: 60,
            right: 16,
            child: Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 50,
                    height: 50,
                    child: CircularProgressIndicator(
                      value: _holdProgress,
                      backgroundColor: Colors.grey[800],
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Colors.blue),
                      strokeWidth: 4,
                    ),
                  ),
                  const Icon(
                    Icons.timer,
                    color: Colors.white,
                    size: 24,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HandTalk'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // Navigate to settings
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Camera preview
          Expanded(
            flex: 3,
            child: _isCameraInitialized && _cameraController != null
                ? CameraView(
                    controller: _cameraController!,
                    onCameraSwitch: _switchCamera,
                    overlay: _buildGestureOverlay(),
                  )
                : Container(
                    color: Colors.black,
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
          ),

          // Gesture info
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).cardColor,
            child: Column(
              children: [
                Text(
                  'Detected: $_detectedGesture',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _confidence,
                  backgroundColor: Colors.grey.shade200,
                ),
              ],
            ),
          ),

          // Typed text
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              child: Text(
                _typedText.isEmpty
                    ? 'Your text will appear here...'
                    : _typedText,
                style: TextStyle(
                  fontSize: 20,
                  color: _typedText.isEmpty ? Colors.grey : Colors.black,
                ),
              ),
            ),
          ),

          // Controls
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildControlButton(
                  icon: Icons.undo,
                  label: 'Undo',
                  onPressed: _undoLast,
                ),
                _buildControlButton(
                  icon: Icons.volume_up,
                  label: 'Speak',
                  onPressed: _speakText,
                ),
                _buildControlButton(
                  icon: Icons.clear,
                  label: 'Clear',
                  onPressed: _clearText,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bolt),
            label: 'Quick',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.school),
            label: 'Train',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.more_horiz),
            label: 'More',
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(icon),
          iconSize: 32,
          onPressed: onPressed,
        ),
        Text(label),
      ],
    );
  }
}
