import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import '../models/sign_entry.dart';
import '../services/speech_recognition_service.dart';
import '../services/asl_lookup_service.dart';
import '../services/text_normalizer.dart';

enum SpeechToSignStatus {
  idle,
  initializing,
  listening,
  processing,
  searching,
  displaying,
  error,
}

/// Central state holder for the Speech → Sign feature.
class SpeechToSignProvider extends ChangeNotifier {
  final SpeechRecognitionService _speechService = SpeechRecognitionService();
  final AslLookupService _lookupService = AslLookupService();

  SpeechToSignStatus _status = SpeechToSignStatus.idle;
  String _transcript = '';
  String _errorMessage = '';
  List<SignEntry> _signQueue = [];
  int _currentSignIndex = 0;

  SpeechToSignStatus get status => _status;
  bool get isListening => _status == SpeechToSignStatus.listening;
  bool get isDisplaying => _status == SpeechToSignStatus.displaying;
  bool get isSearching => _status == SpeechToSignStatus.searching;
  String get transcript => _transcript;
  String get errorMessage => _errorMessage;
  List<SignEntry> get signQueue => _signQueue;
  int get currentSignIndex => _currentSignIndex;

  SignEntry? get currentSign =>
      _signQueue.isNotEmpty && _currentSignIndex < _signQueue.length
          ? _signQueue[_currentSignIndex]
          : null;

  bool get hasMoreSigns => _signQueue.isNotEmpty;

  Future<void> initialize() async {
    if (_status != SpeechToSignStatus.idle) return;
    _setStatus(SpeechToSignStatus.initializing);

    final success = await _speechService.initialize(
      onError: _onSpeechError,
      onStatus: _onSpeechStatus,
    );

    if (success) {
      _setStatus(SpeechToSignStatus.idle);
    } else {
      _setError('Microphone permission denied or speech engine unavailable.');
    }
  }

  Future<void> startListening() async {
    if (_status == SpeechToSignStatus.initializing) return;

    if (!_speechService.isInitialized) {
      await initialize();
    }

    _transcript = '';
    _signQueue = [];
    _currentSignIndex = 0;
    _setStatus(SpeechToSignStatus.listening);

    await _speechService.startListening(onResult: _onSpeechResult);
  }

  Future<void> stopListening() async {
    await _speechService.stopListening();
    if (_transcript.trim().isNotEmpty) {
      await _processTranscript(_transcript);
    } else {
      _setStatus(SpeechToSignStatus.idle);
    }
  }

  Future<void> cancelListening() async {
    await _speechService.cancelListening();
    _transcript = '';
    _signQueue = [];
    _currentSignIndex = 0;
    _setStatus(SpeechToSignStatus.idle);
  }

  void nextSign() {
    if (_signQueue.isEmpty) return;
    _currentSignIndex = (_currentSignIndex + 1) % _signQueue.length;
    notifyListeners();
  }

  void jumpToSign(int index) {
    if (index < 0 || index >= _signQueue.length) return;
    _currentSignIndex = index;
    notifyListeners();
  }

  void replayAll() {
    if (_signQueue.isEmpty) return;
    _currentSignIndex = 0;
    _setStatus(SpeechToSignStatus.displaying);
  }

  void clearAll() {
    _transcript = '';
    _signQueue = [];
    _currentSignIndex = 0;
    _setStatus(SpeechToSignStatus.idle);
  }

  void _onSpeechResult(String text, bool isFinal) {
    _transcript = text;
    notifyListeners();

    if (isFinal && text.trim().isNotEmpty) {
      _processTranscript(text);
    }
  }

  void _onSpeechStatus(String status) {
    if ((status == 'done' || status == 'notListening') &&
        _status == SpeechToSignStatus.listening) {
      if (_transcript.trim().isNotEmpty) {
        _processTranscript(_transcript);
      } else {
        _setStatus(SpeechToSignStatus.idle);
      }
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (error.errorMsg == 'error_no_match') return;
    _setError('Speech error: ${error.errorMsg}');
  }

  Future<void> _processTranscript(String text) async {
    _setStatus(SpeechToSignStatus.processing);
    final words = TextNormalizer.normalize(text);

    if (words.isEmpty) {
      _setStatus(SpeechToSignStatus.idle);
      return;
    }

    _setStatus(SpeechToSignStatus.searching);

    _signQueue = await _lookupService.resolve(
      words,
      onProgress: (soFar) {
        if (soFar.isNotEmpty && _status == SpeechToSignStatus.searching) {
          _signQueue = soFar;
          _currentSignIndex = 0;
          _status = SpeechToSignStatus.displaying;
          notifyListeners();
        }
      },
    );

    _currentSignIndex = 0;

    if (_signQueue.isNotEmpty) {
      _setStatus(SpeechToSignStatus.displaying);
    } else {
      _setStatus(SpeechToSignStatus.idle);
    }
  }

  void _setStatus(SpeechToSignStatus newStatus) {
    _status = newStatus;
    if (newStatus != SpeechToSignStatus.error) _errorMessage = '';
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    _status = SpeechToSignStatus.error;
    notifyListeners();
  }
}
