import 'package:flutter_tts/flutter_tts.dart';
import '../utils/constants.dart';

class TTSService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> init() async {
    await initialize();
  }

  Future<void> initialize() async {
    try {
      await _flutterTts.setLanguage(ttsLanguage);
      await _flutterTts.setSpeechRate(ttsRate);
      await _flutterTts.setVolume(ttsVolume);
      await _flutterTts.setPitch(1.0);
      _isInitialized = true;
      print('✅ TTS initialized');
    } catch (e) {
      print('❌ Error initializing TTS: $e');
    }
  }

  Future<void> speak(String text) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (text.trim().isEmpty) {
      return;
    }

    try {
      await _flutterTts.speak(text);
    } catch (e) {
      print('Error speaking: $e');
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }

  void dispose() {
    _flutterTts.stop();
  }
}
