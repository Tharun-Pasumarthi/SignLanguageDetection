import '../models/models.dart';
import '../utils/constants.dart';

class SmartTypingService {
  String textBuffer = '';
  TypingMode currentMode = TypingMode.letter;
  
  // Hold detection
  String? currentGesture;
  DateTime? gestureStartTime;
  DateTime? lastDetectionTime;
  double holdTime = defaultHoldTime;
  
  // History for undo
  List<Map<String, dynamic>> gestureHistory = [];
  bool sentenceStarted = false;
  
  /// Update gesture hold and check if ready to process
  bool updateGestureHold(String detectedGesture, double confidence) {
    if (confidence < confidenceThreshold) {
      return false;
    }
    
    final now = DateTime.now();
    
    // Check cooldown (prevent double detection)
    if (lastDetectionTime != null) {
      final cooldown = now.difference(lastDetectionTime!).inMilliseconds;
      if (cooldown < 500) {
        return false; // Still in cooldown
      }
    }
    
    // New gesture detected
    if (detectedGesture != currentGesture) {
      currentGesture = detectedGesture;
      gestureStartTime = now;
      return false;
    }
    
    // Same gesture - check hold time
    if (gestureStartTime != null) {
      final holdDuration = now.difference(gestureStartTime!).inSeconds;
      
      if (holdDuration >= holdTime) {
        // Gesture held long enough!
        lastDetectionTime = now;
        gestureStartTime = null;
        return true;
      }
    }
    
    return false;
  }
  
  /// Get hold progress (0.0 to 1.0)
  double getHoldProgress() {
    if (gestureStartTime == null) {
      return 0.0;
    }
    
    final now = DateTime.now();
    final duration = now.difference(gestureStartTime!).inMilliseconds / 1000.0;
    return (duration / holdTime).clamp(0.0, 1.0);
  }
  
  /// Process detected gesture
  Map<String, dynamic> processDetection(String detectedClass, double confidence) {
    final result = {
      'success': false,
      'action': null,
      'text': textBuffer,
      'mode': currentMode,
      'holdProgress': 0.0,
    };
    
    // Check if gesture should be processed
    if (!updateGestureHold(detectedClass, confidence)) {
      result['holdProgress'] = getHoldProgress();
      return result;
    }
    
    // Check if Y gesture for mode switching
    if (detectedClass == 'Y') {
      final action = processControl('Y');
      result['success'] = action['success'];
      result['action'] = action['action'];
      result['text'] = textBuffer;
      result['mode'] = currentMode;
      return result;
    }
    
    // Process control gestures
    if (controls.contains(detectedClass)) {
      final action = processControl(detectedClass);
      result['success'] = action['success'];
      result['action'] = action['action'];
      result['text'] = textBuffer;
      return result;
    }
    
    // Process letters
    if (currentMode == TypingMode.letter && letters.contains(detectedClass)) {
      processLetter(detectedClass);
      result['success'] = true;
      result['action'] = 'ADD_LETTER';
      result['text'] = textBuffer;
      return result;
    }
    
    // Process numbers
    if (currentMode == TypingMode.number && numbers.contains(detectedClass)) {
      processNumber(detectedClass);
      result['success'] = true;
      result['action'] = 'ADD_NUMBER';
      result['text'] = textBuffer;
      return result;
    }
    
    return result;
  }
  
  /// Process control gesture
  Map<String, dynamic> processControl(String control) {
    final action = controlMappings[control] ?? control;
    
    if (action == 'SPACE') {
      textBuffer += ' ';
      gestureHistory.add({'type': 'CONTROL', 'value': 'SPACE'});
      return {'success': true, 'action': 'SPACE'};
    }
    
    if (action == 'BACKSPACE') {
      if (textBuffer.isNotEmpty) {
        textBuffer = textBuffer.substring(0, textBuffer.length - 1);
        gestureHistory.add({'type': 'CONTROL', 'value': 'BACKSPACE'});
        return {'success': true, 'action': 'BACKSPACE'};
      }
      return {'success': false, 'action': 'BACKSPACE'};
    }
    
    if (action == 'MODE_SWITCH') {
      switchMode();
      gestureHistory.add({'type': 'CONTROL', 'value': 'MODE_SWITCH'});
      return {'success': true, 'action': 'MODE_SWITCH_${currentMode.name.toUpperCase()}'};
    }
    
    if (action == 'SEND') {
      return {'success': true, 'action': 'SEND'};
    }
    
    return {'success': false, 'action': null};
  }
  
  /// Process letter
  void processLetter(String letter) {
    final char = autoCapitalize(letter);
    textBuffer += char;
    gestureHistory.add({'type': 'LETTER', 'value': char});
    sentenceStarted = true;
  }
  
  /// Process number
  void processNumber(String number) {
    textBuffer += number;
    gestureHistory.add({'type': 'NUMBER', 'value': number});
  }
  
  /// Auto-capitalize first letter of sentence
  String autoCapitalize(String char) {
    if (!sentenceStarted || 
        textBuffer.endsWith('. ') || 
        textBuffer.endsWith('? ') || 
        textBuffer.endsWith('! ')) {
      return char.toUpperCase();
    }
    return char.toLowerCase();
  }
  
  /// Switch between letter and number modes
  void switchMode() {
    currentMode = currentMode == TypingMode.letter 
        ? TypingMode.number 
        : TypingMode.letter;
  }
  
  /// Undo last character
  bool undo() {
    if (textBuffer.isNotEmpty) {
      textBuffer = textBuffer.substring(0, textBuffer.length - 1);
      if (gestureHistory.isNotEmpty) {
        gestureHistory.removeLast();
      }
      return true;
    }
    return false;
  }
  
  /// Clear all text
  void clear() {
    textBuffer = '';
    gestureHistory.clear();
    sentenceStarted = false;
  }
  
  /// Get word suggestions
  List<String> getWordSuggestions() {
    if (textBuffer.isEmpty) {
      return [];
    }
    
    final words = textBuffer.toLowerCase().split(' ');
    final lastWord = words.isNotEmpty ? words.last : '';
    
    if (lastWord.isEmpty) {
      return [];
    }
    
    // Find matching words
    return commonWords
        .where((w) => w.startsWith(lastWord) && w != lastWord)
        .take(3)
        .toList();
  }
  
  /// Complete word with suggestion
  void completeWord(String suggestion) {
    final words = textBuffer.split(' ');
    if (words.isNotEmpty) {
      words[words.length - 1] = suggestion;
      textBuffer = words.join(' ');
    }
  }
  
  /// Set hold time
  void setHoldTime(double time) {
    holdTime = time.clamp(minHoldTime, maxHoldTime);
  }
}
