// Sign-to-Speech translator (parent dashboard).
//
// The child can:
//   - Fingerspell letters or digits, building a word one symbol at a time.
//   - Sign one-hand or two-hand dynamic words by recording 4-second clips.
//   - All four sub-modes append into ONE shared sentence at the top.
//   - Tap "Speak" on a finished word or on the whole sentence to play TTS.
//
// The Flask backend exposes two open-vocabulary endpoints used here:
//   POST /classify_static   - returns the top static letter / digit prediction
//                              for a single hand-landmark frame.
//   POST /classify_dynamic  - returns the top dynamic word for a 120-frame
//                              landmark sequence (1-hand or 2-hand mode).
//
// These are siblings of /predict and /predict_dynamic but DON'T take a target
// (the translator is open-ended unlike the quiz / instructor flows).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mutemate/config/quiz_api_config.dart';
import 'package:mutemate/services/web_camera_stub.dart'
    if (dart.library.html) 'package:mutemate/services/web_camera.dart';

class SignToSpeechScreen extends StatefulWidget {
  static const String routeName = '/sign-to-speech';

  const SignToSpeechScreen({super.key});

  @override
  State<SignToSpeechScreen> createState() => _SignToSpeechScreenState();
}

class _SignToSpeechScreenState extends State<SignToSpeechScreen>
    with SingleTickerProviderStateMixin {
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _teal = Color(0xFF0D9488);
  static const Color _purple = Color(0xFF7C3AED);
  static const Color _amber = Color(0xFFD97706);

  // ── shared state across all four sub-modes ────────────────────────────────
  final List<String> _sentence = [];

  // Building word state per static family. Kept on the parent so tab
  // switches don't lose what the child has been spelling.
  String _letterWord = '';
  String _digitWord = '';

  // ── TTS ────────────────────────────────────────────────────────────────────
  FlutterTts? _tts;

  // ── camera ─────────────────────────────────────────────────────────────────
  WebCamera? _camera;
  bool _cameraReady = false;
  String? _cameraError;

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      // Trigger rebuild so panels can react to active-tab changes (e.g.
      // start/stop their polling timers).
      if (mounted) setState(() {});
    });
    _initTts();
    _initCamera();
  }

  Future<void> _initTts() async {
    final tts = FlutterTts();
    try {
      await tts.setLanguage('en-US');
      // Slower than typical to give kids time to hear each word, and a
      // higher-than-default pitch so the voice sounds bright / cheerful
      // instead of the Chrome default deep-male voice. 1.0 is neutral,
      // 2.0 is the max - 1.4 is the sweet spot for a friendly tone
      // without sounding cartoonish.
      await tts.setSpeechRate(0.45);
      await tts.setPitch(1.4);
      await tts.setVolume(1.0);

      // Try to pick the most kid-friendly female English voice the
      // browser exposes. Voice names vary by platform, so we score the
      // candidate list by a few hand-picked priority keywords and fall
      // back gracefully if none match. Wait briefly because Chrome
      // populates voices asynchronously after the page loads.
      await _pickKidFriendlyVoice(tts);
    } catch (_) {
      // TTS might be unavailable on some platforms - we still keep the
      // instance and silently no-op on speak() below.
    }
    if (mounted) {
      setState(() => _tts = tts);
    } else {
      try {
        await tts.stop();
      } catch (_) {}
    }
  }

  Future<void> _pickKidFriendlyVoice(FlutterTts tts) async {
    // Try a couple of times because Chrome's speechSynthesis.getVoices()
    // returns [] on first call and only populates after the
    // 'voiceschanged' event fires.
    List<Map>? voices;
    for (int attempt = 0; attempt < 5; attempt++) {
      try {
        final raw = await tts.getVoices;
        if (raw is List) {
          voices = raw
              .whereType<Map>()
              .toList(growable: false);
          if (voices.isNotEmpty) break;
        }
      } catch (_) {
        // Some platforms (notably some macOS Safari builds) throw on
        // getVoices; just bail and keep the engine defaults.
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    if (voices == null || voices.isEmpty) return;

    // Priority keywords - earlier entries score higher. We bias toward
    // explicitly-female English voices that browsers commonly ship.
    const priorities = <String>[
      // Highest priority: voices that browsers tag as "child" or that are
      // known kid-friendly Microsoft / Google voices.
      'kid', 'child', 'jenny', 'aria', 'samantha', 'zira',
      // Fallback: any female English voice.
      'female',
      // Last resort: any English voice (better than a non-English default).
      'en-us', 'en_us', 'english',
    ];

    Map? best;
    int bestScore = -1;
    for (final v in voices) {
      final name = (v['name'] ?? '').toString().toLowerCase();
      final locale = (v['locale'] ?? '').toString().toLowerCase();
      // Reject non-English voices outright - they read English text with a
      // foreign accent that's harder for kids to follow.
      if (!locale.startsWith('en')) continue;

      int score = 0;
      for (int i = 0; i < priorities.length; i++) {
        final kw = priorities[i];
        if (name.contains(kw) || locale.contains(kw)) {
          score = priorities.length - i;
          break;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = v;
      }
    }
    if (best == null) return;
    try {
      await tts.setVoice({
        'name': best['name']?.toString() ?? '',
        'locale': best['locale']?.toString() ?? 'en-US',
      });
    } catch (_) {
      // Some voice payloads aren't accepted by setVoice; silently skip and
      // keep the language / pitch we already set.
    }
  }

  Future<void> _initCamera() async {
    if (!kIsWeb) {
      setState(() => _cameraError =
          'The Sign-to-Speech translator only runs in a desktop browser '
          '(Chrome). Please open MuteMate on a laptop to use this feature.');
      return;
    }
    try {
      final cam = WebCamera();
      cam.buildPreview();
      await cam.start();
      if (!mounted) {
        cam.dispose();
        return;
      }
      setState(() {
        _camera = cam;
        _cameraReady = true;
        _cameraError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _cameraError = 'Camera error: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tts?.stop();
    _camera?.dispose();
    super.dispose();
  }

  // ── sentence operations ───────────────────────────────────────────────────

  Future<void> _speak(String text) async {
    final tts = _tts;
    if (tts == null || text.isEmpty) return;
    try {
      await tts.stop();
      await tts.speak(text);
    } catch (_) {
      // Swallow TTS errors - audio is a nice-to-have, not blocking.
    }
  }

  void _appendWord(String word) {
    final trimmed = word.trim();
    if (trimmed.isEmpty) return;
    setState(() => _sentence.add(trimmed));
    _speak(trimmed);
  }

  void _backspaceWord() {
    if (_sentence.isEmpty) return;
    setState(() => _sentence.removeLast());
  }

  void _clearSentence() {
    setState(() {
      _sentence.clear();
      _letterWord = '';
      _digitWord = '';
    });
  }

  Future<void> _speakSentence() async {
    if (_sentence.isEmpty) return;
    await _speak(_sentence.join(' '));
  }

  // ── letter / digit building-word ops ──────────────────────────────────────

  void _addLetter(String letter) {
    setState(() => _letterWord += letter.toUpperCase());
  }

  void _backspaceLetter() {
    if (_letterWord.isEmpty) return;
    setState(() =>
        _letterWord = _letterWord.substring(0, _letterWord.length - 1));
  }

  void _doneLetterWord() {
    if (_letterWord.isEmpty) return;
    final word = _letterWord;
    setState(() => _letterWord = '');
    _appendWord(word);
  }

  void _addDigit(String digit) {
    setState(() => _digitWord += digit);
  }

  void _backspaceDigit() {
    if (_digitWord.isEmpty) return;
    setState(() =>
        _digitWord = _digitWord.substring(0, _digitWord.length - 1));
  }

  void _doneDigitWord() {
    if (_digitWord.isEmpty) return;
    final word = _digitWord;
    setState(() => _digitWord = '');
    _appendWord(word);
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _navy, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Sign to Speech',
          style: GoogleFonts.nunito(
            color: _navy,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSentenceBar(),
            // Give the camera the lion's share of vertical space - on tall
            // phone-width windows a fixed-height preview was too cramped to
            // sign in. flex 6 vs 5 keeps the tab controls comfortably tall
            // on laptop windows too.
            Expanded(flex: 6, child: _buildCameraView()),
            _buildTabBar(),
            Expanded(flex: 5, child: _buildTabBarView()),
          ],
        ),
      ),
    );
  }

  // ── sentence bar ──────────────────────────────────────────────────────────

  Widget _buildSentenceBar() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.chat_bubble_outline_rounded,
                  color: _navy, size: 18),
              const SizedBox(width: 8),
              Text(
                'Your sentence',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Speak sentence',
                onPressed: _sentence.isEmpty ? null : _speakSentence,
                icon: const Icon(Icons.volume_up_rounded),
                color: _teal,
              ),
              IconButton(
                tooltip: 'Backspace word',
                onPressed: _sentence.isEmpty ? null : _backspaceWord,
                icon: const Icon(Icons.backspace_outlined),
                color: Colors.grey.shade600,
              ),
              IconButton(
                tooltip: 'Clear all',
                onPressed:
                    (_sentence.isEmpty && _letterWord.isEmpty && _digitWord.isEmpty)
                        ? null
                        : _clearSentence,
                icon: const Icon(Icons.delete_outline_rounded),
                color: Colors.red.shade400,
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_sentence.isEmpty)
            Text(
              'Sign letters / digits / words below to build a sentence.',
              style: GoogleFonts.nunito(
                fontSize: 13,
                color: Colors.grey.shade500,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _sentence
                  .map((w) => Chip(
                        backgroundColor: _teal.withValues(alpha: 0.10),
                        side: BorderSide(color: _teal.withValues(alpha: 0.3)),
                        label: Text(
                          w,
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _teal,
                          ),
                        ),
                      ))
                  .toList(),
            ),
        ],
      ),
    );
  }

  // ── shared camera preview ─────────────────────────────────────────────────

  Widget _buildCameraView() {
    // No fixed height - parent gives us an Expanded slot so the preview
    // fills whatever space the column has between the sentence bar and the
    // tab controls. On phone-width portrait windows this turns the cramped
    // 230 px preview into a generous half-screen view that's actually
    // signable in.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox.expand(
          child: Container(
            color: Colors.black,
            child: _cameraError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        _cameraError!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(color: Colors.white70),
                      ),
                    ),
                  )
                : !_cameraReady
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : _camera!.buildPreview(),
          ),
        ),
      ),
    );
  }

  // ── tabs ──────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        elevation: 0,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(10),
            ),
            indicatorPadding: const EdgeInsets.all(4),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey.shade600,
            labelStyle: GoogleFonts.nunito(
                fontWeight: FontWeight.w800, fontSize: 12),
            unselectedLabelStyle: GoogleFonts.nunito(
                fontWeight: FontWeight.w700, fontSize: 12),
            tabs: const [
              Tab(text: 'Letters'),
              Tab(text: 'Digits'),
              Tab(text: '1-Hand'),
              Tab(text: '2-Hand'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBarView() {
    final activeIdx = _tabController.index;
    return TabBarView(
      controller: _tabController,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _StaticTabPanel(
          family: 'letters',
          accent: _navy,
          camera: _camera,
          cameraReady: _cameraReady,
          isActive: activeIdx == 0,
          buildingWord: _letterWord,
          onAdd: _addLetter,
          onBackspace: _backspaceLetter,
          onDoneWord: _doneLetterWord,
        ),
        _StaticTabPanel(
          family: 'digits',
          accent: _amber,
          camera: _camera,
          cameraReady: _cameraReady,
          isActive: activeIdx == 1,
          buildingWord: _digitWord,
          onAdd: _addDigit,
          onBackspace: _backspaceDigit,
          onDoneWord: _doneDigitWord,
        ),
        _DynamicTabPanel(
          mode: '1-hand',
          accent: _teal,
          camera: _camera,
          cameraReady: _cameraReady,
          isActive: activeIdx == 2,
          onWordRecognised: _appendWord,
        ),
        _DynamicTabPanel(
          mode: '2-hand',
          accent: _purple,
          camera: _camera,
          cameraReady: _cameraReady,
          isActive: activeIdx == 3,
          onWordRecognised: _appendWord,
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────────────────────────────────────
// Static tab (Letters / Digits)
// ────────────────────────────────────────────────────────────────────────────

class _StaticTabPanel extends StatefulWidget {
  final String family; // 'letters' | 'digits'
  final Color accent;
  final WebCamera? camera;
  final bool cameraReady;
  final bool isActive;
  final String buildingWord;
  final void Function(String) onAdd;
  final VoidCallback onBackspace;
  final VoidCallback onDoneWord;

  const _StaticTabPanel({
    required this.family,
    required this.accent,
    required this.camera,
    required this.cameraReady,
    required this.isActive,
    required this.buildingWord,
    required this.onAdd,
    required this.onBackspace,
    required this.onDoneWord,
  });

  @override
  State<_StaticTabPanel> createState() => _StaticTabPanelState();
}

class _StaticTabPanelState extends State<_StaticTabPanel> {
  static const Duration _pollInterval = Duration(milliseconds: 500);
  static const double _minDisplayConf = 0.45;

  Timer? _pollTimer;
  String? _detected;
  double _detectedConf = 0.0;
  bool _handVisible = false;
  bool _inFlight = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _startPolling();
  }

  @override
  void didUpdateWidget(covariant _StaticTabPanel old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) {
      _startPolling();
    } else if (!widget.isActive && old.isActive) {
      _stopPolling();
    }
  }

  @override
  void dispose() {
    _stopPolling();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
    _poll();
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _poll() async {
    if (_inFlight || !mounted) return;
    final cam = widget.camera;
    if (cam == null || !widget.cameraReady) return;

    final lm = cam.getLandmarks();
    if (lm == null) {
      if (mounted) {
        setState(() {
          _handVisible = false;
          _detected = null;
          _detectedConf = 0.0;
        });
      }
      return;
    }

    _inFlight = true;
    try {
      final response = await http
          .post(
            QuizApiConfig.classifyStatic(),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'family': widget.family,
              'frames': [lm],
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (!mounted) return;
      if (response.statusCode != 200) {
        setState(() => _detected = null);
        return;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final pred = data['predicted'];
      final conf = (data['confidence'] as num?)?.toDouble() ?? 0.0;
      final handDetected = data['hand_detected'] == true;

      setState(() {
        _handVisible = handDetected;
        _detected = pred is String ? pred : null;
        _detectedConf = conf;
      });
    } catch (_) {
      // Network jitter is expected on a 2 Hz polling loop. Don't disturb
      // the UI on a single failure - the next tick will re-sync.
    } finally {
      _inFlight = false;
    }
  }

  // ── build ─────────────────────────────────────────────────────────────────

  bool get _canAdd =>
      _handVisible && _detected != null && _detectedConf >= _minDisplayConf;

  @override
  Widget build(BuildContext context) {
    final family = widget.family;
    final isLetter = family == 'letters';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Live detected sign card
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _detectedCard(isLetter),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: _buildingWordCard(isLetter),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Action buttons row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      widget.buildingWord.isEmpty ? null : widget.onBackspace,
                  icon: const Icon(Icons.backspace_outlined, size: 18),
                  label: Text(
                    'Erase',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.grey.shade700,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _canAdd
                      ? () => widget.onAdd(_detected!)
                      : null,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: Text(
                    isLetter ? 'Add Letter' : 'Add Digit',
                    style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed:
                  widget.buildingWord.isEmpty ? null : widget.onDoneWord,
              icon: const Icon(Icons.volume_up_rounded, size: 20),
              label: Text(
                isLetter ? 'Done — Speak Word' : 'Done — Speak Number',
                style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w800, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _hintBlock(isLetter),
        ],
      ),
    );
  }

  Widget _detectedCard(bool isLetter) {
    final inactive = !_handVisible || _detected == null;
    final pct = (_detectedConf * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Detected',
            style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.grey.shade500,
                letterSpacing: 0.6),
          ),
          const SizedBox(height: 6),
          Text(
            inactive ? '—' : _detected!.toUpperCase(),
            style: GoogleFonts.nunito(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: inactive ? Colors.grey.shade400 : widget.accent,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            inactive ? 'No hand seen' : '$pct% confident',
            style: GoogleFonts.nunito(
                fontSize: 11,
                color: inactive ? Colors.grey.shade400 : Colors.grey.shade600,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildingWordCard(bool isLetter) {
    final word = widget.buildingWord;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: widget.accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isLetter ? 'Building word' : 'Building number',
            style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: widget.accent,
                letterSpacing: 0.6),
          ),
          const SizedBox(height: 6),
          Text(
            word.isEmpty ? '_' : _spaced(word),
            style: GoogleFonts.nunito(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: word.isEmpty ? Colors.grey.shade400 : widget.accent,
              height: 1.1,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            word.isEmpty
                ? (isLetter
                    ? 'Tap "Add Letter" when you see the right letter.'
                    : 'Tap "Add Digit" to build a number.')
                : '${word.length} ${word.length == 1 ? "char" : "chars"}',
            style: GoogleFonts.nunito(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String _spaced(String s) => s.split('').join(' ');

  Widget _hintBlock(bool isLetter) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded,
              color: widget.accent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isLetter
                  ? 'Hold each ASL letter steady and tap "Add Letter". When the word is complete, tap "Done — Speak Word" to add it to your sentence and play the audio.'
                  : 'Form each ASL digit (0-10) and tap "Add Digit". When you have your number, tap "Done — Speak Number".',
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                  height: 1.4,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────────────────────
// Dynamic tab (1-Hand / 2-Hand)
// ────────────────────────────────────────────────────────────────────────────

enum _DynPhase { idle, countdown, recording, classifying, result }

class _DynamicTabPanel extends StatefulWidget {
  final String mode; // '1-hand' | '2-hand'
  final Color accent;
  final WebCamera? camera;
  final bool cameraReady;
  final bool isActive;
  final void Function(String) onWordRecognised;

  const _DynamicTabPanel({
    required this.mode,
    required this.accent,
    required this.camera,
    required this.cameraReady,
    required this.isActive,
    required this.onWordRecognised,
  });

  @override
  State<_DynamicTabPanel> createState() => _DynamicTabPanelState();
}

class _DynamicTabPanelState extends State<_DynamicTabPanel> {
  // Match the LSTM training setup (SEQUENCE_LENGTH = 120 frames, 30 FPS).
  static const int _seqLen = 120;
  static const Duration _frameInterval = Duration(milliseconds: 33);
  static const double _acceptThresh = 0.60;

  _DynPhase _phase = _DynPhase.idle;
  int _countdownValue = 2;
  Timer? _countdownTimer;
  double _recordProgress = 0.0;

  String? _lastPredicted;
  double _lastConf = 0.0;
  bool _lastAccepted = false;
  String? _errorMessage;

  @override
  void didUpdateWidget(covariant _DynamicTabPanel old) {
    super.didUpdateWidget(old);
    if (!widget.isActive && old.isActive) {
      // User left this tab mid-flow - cancel any in-progress recording UI.
      _resetIfBusy();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _resetIfBusy() {
    _countdownTimer?.cancel();
    if (_phase != _DynPhase.idle && _phase != _DynPhase.result) {
      setState(() {
        _phase = _DynPhase.idle;
        _recordProgress = 0.0;
      });
    }
  }

  void _startCountdown() {
    if (!widget.cameraReady || widget.camera == null) return;
    setState(() {
      _phase = _DynPhase.countdown;
      _countdownValue = 2;
      _errorMessage = null;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdownValue <= 1) {
        t.cancel();
        _startRecording();
      } else {
        if (mounted) setState(() => _countdownValue--);
      }
    });
  }

  Future<void> _startRecording() async {
    if (!mounted) return;
    setState(() {
      _phase = _DynPhase.recording;
      _recordProgress = 0.0;
    });

    final List<dynamic> sequence = [];
    final progressTimer = Timer.periodic(
      Duration(milliseconds: (_seqLen * 33) ~/ 40),
      (_) {
        if (mounted) {
          setState(() {
            _recordProgress = (_recordProgress + 1 / 40).clamp(0.0, 1.0);
          });
        }
      },
    );

    final cam = widget.camera;
    for (int i = 0; i < _seqLen; i++) {
      if (widget.mode == '2-hand') {
        final all = cam?.getAllLandmarks() ?? [];
        sequence.add(all);
      } else {
        final lm = cam?.getLandmarks();
        sequence.add(lm ?? List.generate(21, (_) => [0.0, 0.0, 0.0]));
      }
      if (i < _seqLen - 1) await Future<void>.delayed(_frameInterval);
    }

    progressTimer.cancel();
    if (!mounted) return;
    setState(() {
      _recordProgress = 1.0;
      _phase = _DynPhase.classifying;
    });

    await _classify(sequence);
  }

  Future<void> _classify(List<dynamic> sequence) async {
    try {
      final response = await http
          .post(
            QuizApiConfig.classifyDynamic(),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'mode': widget.mode,
              'sequence': sequence,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;
      if (response.statusCode != 200) {
        setState(() {
          _errorMessage =
              'Server error (${response.statusCode}). Please try again.';
          _phase = _DynPhase.idle;
        });
        return;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final pred = data['predicted'];
      final conf = (data['confidence'] as num?)?.toDouble() ?? 0.0;
      final accepted = pred is String && conf >= _acceptThresh;

      setState(() {
        _lastPredicted = pred is String ? pred : null;
        _lastConf = conf;
        _lastAccepted = accepted;
        _phase = _DynPhase.result;
      });

      if (accepted) {
        // Auto-append the word to the shared sentence and play TTS.
        widget.onWordRecognised(_humanize(pred));
      }
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Server did not respond. Is the Flask server running?';
        _phase = _DynPhase.idle;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not reach the server: $e';
        _phase = _DynPhase.idle;
      });
    }
  }

  String _humanize(String label) {
    // dyn labels like "thank_you" become "thank you" for TTS / sentence.
    return label.replaceAll('_', ' ');
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _statusCard(),
          const SizedBox(height: 12),
          _actionRow(),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                _errorMessage!,
                style: GoogleFonts.nunito(
                    color: Colors.red.shade800, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          const SizedBox(height: 12),
          _hintBlock(),
        ],
      ),
    );
  }

  Widget _statusCard() {
    String title;
    String subtitle;
    Color color = widget.accent;
    Widget? body;

    switch (_phase) {
      case _DynPhase.idle:
        title = 'Ready when you are';
        subtitle = widget.mode == '1-hand'
            ? 'Press Record, then sign a one-handed dynamic word.'
            : 'Press Record, then sign a two-handed dynamic word.';
        break;
      case _DynPhase.countdown:
        title = 'Get ready...';
        subtitle = 'Recording starts in $_countdownValue';
        body = Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: widget.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border:
                    Border.all(color: widget.accent.withValues(alpha: 0.4)),
              ),
              child: Center(
                child: Text(
                  '$_countdownValue',
                  style: GoogleFonts.nunito(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: widget.accent),
                ),
              ),
            ),
          ),
        );
        break;
      case _DynPhase.recording:
        title = 'Recording...';
        subtitle = 'Sign now! Hold for 4 seconds.';
        body = Padding(
          padding: const EdgeInsets.only(top: 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _recordProgress,
              minHeight: 10,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(widget.accent),
            ),
          ),
        );
        break;
      case _DynPhase.classifying:
        title = 'Analyzing your sign...';
        subtitle = 'Just a moment';
        body = Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: widget.accent,
              ),
            ),
          ),
        );
        break;
      case _DynPhase.result:
        final pct = (_lastConf * 100).round();
        if (_lastAccepted) {
          color = Colors.green.shade700;
          title = 'Added: ${_humanize(_lastPredicted!)}';
          subtitle = '$pct% confident — added to your sentence';
        } else {
          color = Colors.orange.shade700;
          title = _lastPredicted == null
              ? 'No clear sign detected'
              : 'Closest match: ${_humanize(_lastPredicted!)}';
          subtitle = _lastPredicted == null
              ? 'Try recording again with a clearer motion.'
              : 'Confidence $pct% (need 60%). Tap Record to try again.';
        }
        break;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.nunito(
                fontSize: 12,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
                height: 1.35),
          ),
          if (body != null) body,
        ],
      ),
    );
  }

  Widget _actionRow() {
    final canRecord = widget.cameraReady &&
        widget.camera != null &&
        (_phase == _DynPhase.idle || _phase == _DynPhase.result);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: canRecord ? _startCountdown : null,
        icon: const Icon(Icons.fiber_manual_record_rounded, size: 20),
        label: Text(
          _phase == _DynPhase.result
              ? 'Record Another Sign'
              : 'Record Sign (4s)',
          style: GoogleFonts.nunito(
              fontWeight: FontWeight.w800, fontSize: 15),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: widget.accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _hintBlock() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            widget.mode == '1-hand'
                ? Icons.front_hand_outlined
                : Icons.handshake_outlined,
            color: widget.accent,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.mode == '1-hand'
                  ? 'One-hand dynamic words include: hello, yes, no, please, thank you, sorry, eat, drink, sleep, water, home, mom, dad, happy, J, Z, I, you.'
                  : 'Two-hand dynamic words include: want, stop, help, goodbye, friend, play, go, school. Make sure BOTH hands are visible.',
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                  height: 1.4,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
