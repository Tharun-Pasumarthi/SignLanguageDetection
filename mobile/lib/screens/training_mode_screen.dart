import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../utils/constants.dart';
import '../services/ml_service.dart';
import '../utils/hand_detector.dart';
import '../widgets/camera_view.dart';
import '../providers/camera_provider.dart';

class TrainingModeScreen extends ConsumerStatefulWidget {
  const TrainingModeScreen({super.key});

  @override
  ConsumerState<TrainingModeScreen> createState() => _TrainingModeScreenState();
}

class _TrainingModeScreenState extends ConsumerState<TrainingModeScreen> {
  final MLService _mlService = MLService();
  HandDetector? _handDetector;
  CameraProvider? _cameraProvider;

  String _currentTarget = 'A';
  int _currentIndex = 0;
  int _successCount = 0;
  int _attemptCount = 0;
  double _lastConfidence = 0.0;
  bool _isCorrect = false;
  bool _showFeedback = false;

  final List<String> _trainingSet = [];

  @override
  void initState() {
    super.initState();
    _initializeTraining();
    _initializeCamera();
  }

  void _initializeTraining() {
    // Start with letters A-Z
    _trainingSet.addAll(letters);
    _currentTarget = _trainingSet[_currentIndex];
  }

  Future<void> _initializeCamera() async {
    try {
      await _mlService.initialize();
      _handDetector = HandDetector();
      _cameraProvider = CameraProvider();

      await _cameraProvider!.initialize(
        handDetector: _handDetector!,
        mlService: _mlService,
      );

      // Listen to gesture changes
      _cameraProvider!.addListener(_onGestureDetected);

      setState(() {});
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  void _onGestureDetected() {
    if (_showFeedback || _cameraProvider == null) return;

    final detected = _cameraProvider!.currentGesture;
    final confidence = _cameraProvider!.currentConfidence;

    if (detected == null) return;

    setState(() {
      _lastConfidence = confidence;

      if (detected == _currentTarget && confidence > confidenceThreshold) {
        _isCorrect = true;
        _successCount++;
        _showFeedback = true;

        Future.delayed(const Duration(seconds: 2), () {
          _moveToNext();
        });
      }
    });

    _attemptCount++;
  }

  void _moveToNext() {
    setState(() {
      _showFeedback = false;
      _isCorrect = false;
      _lastConfidence = 0.0;

      if (_currentIndex < _trainingSet.length - 1) {
        _currentIndex++;
        _currentTarget = _trainingSet[_currentIndex];
      } else {
        // Training complete
        _showCompletionDialog();
      }
    });
  }

  void _skipCurrent() {
    setState(() {
      _showFeedback = false;
      _isCorrect = false;
      _lastConfidence = 0.0;

      if (_currentIndex < _trainingSet.length - 1) {
        _currentIndex++;
        _currentTarget = _trainingSet[_currentIndex];
      }
    });
  }

  void _showCompletionDialog() {
    final accuracy = _attemptCount > 0
        ? (_successCount / _attemptCount * 100).toStringAsFixed(1)
        : '0.0';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.emoji_events, color: Colors.amber, size: 32),
            SizedBox(width: 12),
            Text('Training Complete!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Great job! You completed the training session.'),
            const SizedBox(height: 16),
            _buildStatRow('Success Rate', '$accuracy%'),
            _buildStatRow('Successful', '$_successCount'),
            _buildStatRow('Total Attempts', '$_attemptCount'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _resetTraining();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _resetTraining() {
    setState(() {
      _currentIndex = 0;
      _successCount = 0;
      _attemptCount = 0;
      _currentTarget = _trainingSet[0];
      _lastConfidence = 0.0;
      _isCorrect = false;
      _showFeedback = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = (_currentIndex + 1) / _trainingSet.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Training Mode'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetTraining,
            tooltip: 'Reset Training',
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress bar
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Colors.grey.shade200,
          ),

          const SizedBox(height: 16),

          // Progress text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Progress: ${_currentIndex + 1}/${_trainingSet.length}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Success: $_successCount',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Target gesture display
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.secondary,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  'Show this gesture:',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _currentTarget,
                  style: const TextStyle(
                    fontSize: 80,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 4,
                  ),
                )
                    .animate(
                      onPlay: (controller) => controller.repeat(),
                    )
                    .scale(
                      begin: const Offset(0.95, 0.95),
                      end: const Offset(1.0, 1.0),
                      duration: 1000.ms,
                      curve: Curves.easeInOut,
                    ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Camera view
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    // Camera view
                    if (_cameraProvider != null &&
                        _cameraProvider!.controller != null)
                      CameraView(
                        controller: _cameraProvider!.controller!,
                      )
                    else
                      const Center(
                        child: CircularProgressIndicator(),
                      ),

                    // Feedback overlay
                    if (_showFeedback)
                      Positioned.fill(
                        child: Container(
                          color: _isCorrect
                              ? Colors.green.withOpacity(0.3)
                              : Colors.red.withOpacity(0.3),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: _isCorrect ? Colors.green : Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isCorrect ? Icons.check : Icons.close,
                                size: 64,
                                color: Colors.white,
                              ),
                            ).animate().scale(
                                  duration: 300.ms,
                                  curve: Curves.elasticOut,
                                ),
                          ),
                        ),
                      ),

                    // Confidence indicator
                    if (!_showFeedback)
                      Positioned(
                        bottom: 16,
                        left: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Confidence',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${(_lastConfidence * 100).toInt()}%',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: _lastConfidence,
                                  minHeight: 8,
                                  backgroundColor:
                                      Colors.white.withOpacity(0.3),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _lastConfidence > 0.85
                                        ? Colors.green
                                        : Colors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Control buttons
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _skipCurrent,
                    icon: const Icon(Icons.skip_next),
                    label: const Text('Skip'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showCompletionDialog(),
                    icon: const Icon(Icons.stop),
                    label: const Text('End Training'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _cameraProvider?.removeListener(_onGestureDetected);
    _cameraProvider?.dispose();
    _handDetector?.dispose();
    _mlService.dispose();
    super.dispose();
  }
}
