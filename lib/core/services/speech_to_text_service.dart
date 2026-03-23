// ignore_for_file: deprecated_member_use

import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechToTextService {
  SpeechToTextService({SpeechToText? speechToText})
      : _speechToText = speechToText ?? SpeechToText();

  final SpeechToText _speechToText;
  bool _isInitialized = false;
  bool _isAvailable = false;
  String? _selectedLocaleId;

  bool get isListening => _speechToText.isListening;
  bool get isAvailable => _isAvailable;

  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(SpeechRecognitionError error)? onError,
  }) async {
    if (_isInitialized) {
      return _isAvailable;
    }

    _isAvailable = await _speechToText.initialize(
      onStatus: onStatus,
      onError: onError,
      debugLogging: false,
    );

    if (_isAvailable) {
      final locales = await _speechToText.locales();
      final localeIds = locales.cast<dynamic>().map((locale) {
        if (locale == null) {
          return null;
        }
        final localeId = locale.localeId;
        return localeId;
      }).whereType<String>().toList();

      if (localeIds.contains('ko_KR')) {
        _selectedLocaleId = 'ko_KR';
      } else if (localeIds.contains('ko-KR')) {
        _selectedLocaleId = 'ko-KR';
      } else if (localeIds.isNotEmpty) {
        _selectedLocaleId = localeIds.first;
      }
    }

    _isInitialized = true;
    return _isAvailable;
  }

  Future<void> startListening({
    required void Function(SpeechRecognitionResult result) onResult,
    void Function(String status)? onStatus,
    void Function(SpeechRecognitionError error)? onError,
  }) async {
    final available = await initialize(
      onStatus: onStatus,
      onError: onError,
    );

    if (!available) {
      throw StateError('음성 인식을 사용할 수 없습니다.');
    }

    await _speechToText.listen(
      onResult: onResult,
      localeId: _selectedLocaleId,
      listenMode: ListenMode.confirmation,
      partialResults: true,
      cancelOnError: true,
      pauseFor: const Duration(seconds: 3),
      listenFor: const Duration(seconds: 60),
    );
  }

  Future<void> stopListening() async {
    if (_speechToText.isListening) {
      await _speechToText.stop();
    }
  }
}
