import 'dart:typed_data';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../utils/constants.dart';

class MLService {
  Interpreter? _interpreter;
  bool _isInitialized = false;
  
  bool get isInitialized => _isInitialized;
  
  Future<void> initialize() async {
    try {
      // Load model
      _interpreter = await Interpreter.fromAsset(modelPath);
      _isInitialized = true;
      print('✅ ML Model loaded successfully');
      print('   Input shape: ${_interpreter!.getInputTensors()}');
      print('   Output shape: ${_interpreter!.getOutputTensors()}');
    } catch (e) {
      print('❌ Error loading ML model: $e');
      _isInitialized = false;
    }
  }
  
  /// Predict gesture from hand landmarks
  /// Input: 63 features (21 landmarks × 3 coordinates)
  /// Output: 39 class probabilities
  Future<Map<String, dynamic>?> predict(List<double> landmarks) async {
    if (!_isInitialized || _interpreter == null) {
      return null;
    }
    
    if (landmarks.length != 63) {
      print('Invalid landmarks length: ${landmarks.length}, expected 63');
      return null;
    }
    
    try {
      // Prepare input
      var input = Float32List(63);
      for (int i = 0; i < 63; i++) {
        input[i] = landmarks[i];
      }
      
      // Reshape for model [1, 63]
      var inputReshaped = input.reshape([1, 63]);
      
      // Prepare output [1, 39]
      var output = List.filled(1, List.filled(numClasses, 0.0)).reshape([1, numClasses]);
      
      // Run inference
      _interpreter!.run(inputReshaped, output);
      
      // Get probabilities
      List<double> probabilities = List<double>.from(output[0]);
      
      // Find max probability and index
      double maxProb = 0;
      int maxIndex = 0;
      for (int i = 0; i < probabilities.length; i++) {
        if (probabilities[i] > maxProb) {
          maxProb = probabilities[i];
          maxIndex = i;
        }
      }
      
      // Get class name
      String className = allClasses[maxIndex];
      
      return {
        'className': className,
        'confidence': maxProb,
        'probabilities': probabilities,
      };
    } catch (e) {
      print('Error during prediction: $e');
      return null;
    }
  }
  
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isInitialized = false;
  }
}
