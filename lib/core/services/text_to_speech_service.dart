import 'package:flutter/services.dart';

class TextToSpeechService {
  TextToSpeechService();

  static const _channel = MethodChannel('capstonedemo/text_to_speech');
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }

    await _channel.invokeMethod<void>('initialize');
    _isInitialized = true;
  }

  Future<void> speak(String text) async {
    await initialize();
    await _channel.invokeMethod<void>('speak', {
      'text': text,
      'language': 'ko-KR',
      'speechRate': 0.42,
      'pitch': 1.0,
    });
  }

  Future<void> stop() {
    return _channel.invokeMethod<void>('stop');
  }
}
