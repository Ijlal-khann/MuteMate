import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

class SpeechService {
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _isInitialized = false;

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;

  Future<bool> initialize() async {
    _isInitialized = await _speech.initialize(
      onStatus: (status) {
        debugPrint('[Speech] status: $status');
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
        }
      },
      onError: (error) {
        debugPrint('[Speech] error: ${error.errorMsg} permanent:${error.permanent}');
        _isListening = false;
      },
      debugLogging: true,
    );
    debugPrint('[Speech] initialized: $_isInitialized');
    return _isInitialized;
  }

  void startListening({
    required void Function(String words) onResult,
    required void Function() onDone,
    Duration silenceTimeout = const Duration(seconds: 4),
  }) {
    if (!_isInitialized || _isListening) return;
    _isListening = true;
    debugPrint('[Speech] startListening...');

    _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        debugPrint('[Speech] result: "${result.recognizedWords}" final:${result.finalResult}');
        onResult(result.recognizedWords);
        if (result.finalResult) {
          _isListening = false;
          onDone();
        }
      },
      pauseFor: silenceTimeout,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.confirmation,
      ),
    );
  }

  void stopListening() {
    _speech.stop();
    _isListening = false;
  }

  void cancel() {
    _speech.cancel();
    _isListening = false;
  }
}
