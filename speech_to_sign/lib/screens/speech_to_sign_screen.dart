import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../services/speech_service.dart';
import '../services/asl_service.dart';
import '../utils/word_normalizer.dart';
import '../widgets/mic_button.dart';
import '../widgets/asl_video_player.dart';
import '../widgets/word_badge.dart';

enum AppState { idle, listening, loading, playing, permissionDenied }

class SpeechToSignScreen extends StatefulWidget {
  const SpeechToSignScreen({super.key});

  @override
  State<SpeechToSignScreen> createState() => _SpeechToSignScreenState();
}

class _SpeechToSignScreenState extends State<SpeechToSignScreen> {
  final SpeechService _speechService = SpeechService();
  final AslService _aslService = AslService();

  AppState _appState = AppState.idle;
  String _liveTranscript = '';
  List<String> _words = [];
  List<String?> _videoUrls = [];
  int _currentIndex = 0;
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    final ok = await _speechService.initialize();
    if (!ok && mounted) {
      setState(() => _appState = AppState.permissionDenied);
    }
  }

  void _toggleListening() {
    if (_appState == AppState.listening) {
      _speechService.stopListening();
      final transcript = _liveTranscript;
      setState(() => _appState = AppState.loading);
      _processTranscript(transcript);
      return;
    }

    if (_appState != AppState.idle) return;

    setState(() {
      _appState = AppState.listening;
      _liveTranscript = '';
    });

    _speechService.startListening(
      onResult: (words) {
        if (mounted) setState(() => _liveTranscript = words);
      },
      onDone: () {
        if (mounted) {
          final transcript = _liveTranscript;
          setState(() => _appState = AppState.loading);
          _processTranscript(transcript);
        }
      },
    );
  }

  Future<void> _processTranscript(String transcript) async {
    final words = WordNormalizer.filterAndNormalize(transcript);
    if (words.isEmpty) {
      setState(() => _appState = AppState.idle);
      return;
    }

    List<String?> urls;
    try {
      urls = await _aslService
          .fetchVideoUrls(words)
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      if (mounted) {
        setState(() => _appState = AppState.idle);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Could not reach the server. Check your connection.',
              style: TextStyle(fontSize: 16),
            ),
            backgroundColor: const Color(0xFFE53935),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
          ),
        );
      }
      return;
    }

    final validPairs = <MapEntry<String, String>>[];
    for (int i = 0; i < words.length; i++) {
      if (urls[i] != null) validPairs.add(MapEntry(words[i], urls[i]!));
    }

    if (validPairs.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              "We don't know those signs yet! Try: hello, yes, no, help",
              style: TextStyle(fontSize: 16),
            ),
            backgroundColor: const Color(0xFFFF6D00),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
        setState(() => _appState = AppState.idle);
      }
      return;
    }

    setState(() {
      _words = validPairs.map((e) => e.key).toList();
      _videoUrls = validPairs.map((e) => e.value as String?).toList();
      _currentIndex = 0;
      _appState = AppState.playing;
    });

    _playNext(0);
  }

  Future<void> _playNext(int index) async {
    if (index >= _videoUrls.length) {
      await _videoController?.pause();
      final finishedController = _videoController;
      if (finishedController != null) {
        Future.delayed(const Duration(milliseconds: 600), () {
          finishedController.dispose();
        });
      }
      // Brief delay so the last sign isn't cut off abruptly, then reset.
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) _resetApp();
      });
      return;
    }

    final url = _videoUrls[index];
    if (url == null) {
      _playNext(index + 1);
      return;
    }

    final oldController = _videoController;
    final newController = VideoPlayerController.networkUrl(Uri.parse(url));

    try {
      await newController
          .initialize()
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      newController.dispose();
      _playNext(index + 1);
      return;
    }

    await newController.setVolume(0.0);
    await newController.setPlaybackSpeed(0.8);

    if (!mounted) {
      newController.dispose();
      return;
    }

    setState(() {
      _videoController = newController;
      _currentIndex = index;
    });

    await newController.play();
    // Delay disposing the old controller until after the AnimatedSwitcher
    // transition finishes; otherwise the outgoing VideoPlayer still references
    // a disposed controller and throws a framework assertion.
    if (oldController != null) {
      Future.delayed(const Duration(milliseconds: 600), () {
        oldController.dispose();
      });
    }
  }

  void _onVideoEnd() {
    // Short pause between signs so the child can process each word.
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _playNext(_currentIndex + 1);
    });
  }

  void _resetApp() {
    _videoController?.dispose();
    _videoController = null;
    setState(() {
      _appState = AppState.idle;
      _liveTranscript = '';
      _words = [];
      _videoUrls = [];
      _currentIndex = 0;
    });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _speechService.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE3F2FD), Color(0xFFF3E5F5)],
          ),
        ),
        child: SafeArea(child: _buildMainContent()),
      ),
    );
  }

  Widget _buildMainContent() {
    return Column(
      children: [
        _buildTitle(),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF7C4DFF).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: Text('👋', style: TextStyle(fontSize: 30)),
            ),
          ),
          const SizedBox(width: 14),
          const Text(
            'Talk & Sign!',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: Color(0xFF5C2D91),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_appState == AppState.permissionDenied) {
      return _buildPermissionDeniedView();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        children: [
          _buildVideoArea(),
          const SizedBox(height: 20),
          _buildWordArea(),
          const SizedBox(height: 24),
          _buildProgressStars(),
          const SizedBox(height: 32),
          if (_appState != AppState.playing && _appState != AppState.loading)
            MicButton(
              isListening: _appState == AppState.listening,
              onTap: _toggleListening,
            ),
          if (_appState == AppState.loading)
            const Column(
              children: [
                CircularProgressIndicator(color: Color(0xFF7C4DFF)),
                SizedBox(height: 12),
                Text(
                  'Finding signs...',
                  style: TextStyle(
                    fontSize: 18,
                    color: Color(0xFF5C5C8A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 20),
          _buildTranscriptArea(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildVideoArea() {
    final bool hasVideo =
        _videoController != null && _videoController!.value.isInitialized;

    // Fixed portrait 9:16 frame so the layout never jumps between
    // placeholder and playing states.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 640),
        child: AspectRatio(
          aspectRatio: 9 / 16,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: hasVideo
                ? AslVideoPlayer(
                    key: ValueKey(_currentIndex),
                    controller: _videoController!,
                    onVideoEnd: _onVideoEnd,
                  )
                : Container(
                    key: const ValueKey('placeholder'),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.85),
                          const Color(0xFFF3E5F5).withValues(alpha: 0.85),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: const Color(0xFF7C4DFF).withValues(alpha: 0.25),
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🤟', style: TextStyle(fontSize: 96)),
                          const SizedBox(height: 16),
                          Text(
                            'Sign videos\nwill appear here',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              color: const Color(0xFF5C2D91)
                                  .withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildWordArea() {
    if (_words.isEmpty) return const SizedBox.shrink();
    final word = _currentIndex < _words.length ? _words[_currentIndex] : '';
    if (word.isEmpty) return const SizedBox.shrink();
    return WordBadge(word: word, colorIndex: _currentIndex);
  }

  Widget _buildProgressStars() {
    if (_words.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_words.length, (i) {
        final done = i < _currentIndex;
        final current = i == _currentIndex && _appState == AppState.playing;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontSize: current ? 32 : 22,
            ),
            child: Text(done ? '⭐' : (current ? '🌟' : '☆')),
          ),
        );
      }),
    );
  }

  Widget _buildTranscriptArea() {
    if (_liveTranscript.isEmpty && _appState != AppState.listening) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF7C4DFF).withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          const Text('🎤', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _liveTranscript.isEmpty
                  ? 'Say something...'
                  : _liveTranscript,
              style: TextStyle(
                fontSize: 20,
                color: _liveTranscript.isEmpty
                    ? Colors.grey[400]
                    : const Color(0xFF3D3D6B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionDeniedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 20,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('😕', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 16),
              const Text(
                'Oops!',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF5C2D91),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'We need your microphone.\nAsk a grown-up to help!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  color: Color(0xFF5C5C8A),
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _initSpeech,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C4DFF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }

}
