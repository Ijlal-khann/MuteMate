import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mutemate/config/app_config.dart';

class FeatureInstructorScreen extends StatefulWidget {
  static const String routeName = '/feature-instructor';
  const FeatureInstructorScreen({super.key});

  @override
  State<FeatureInstructorScreen> createState() =>
      _FeatureInstructorScreenState();
}

class _FeatureInstructorScreenState extends State<FeatureInstructorScreen> {
  // ── State ──────────────────────────────────────────────────────────────────
  XFile? _selectedVideo;
  int _videoFileSize = 0;
  String _language = 'English';
  bool _isLoading = false;

  String? _translatedText;
  String? _reasoning;
  String? _audioBase64;

  bool _showReasoning = false;
  bool _isPlaying = false;

  final AudioPlayer _audioPlayer = AudioPlayer();
  final ImagePicker _picker = ImagePicker();

  // ── Colors ─────────────────────────────────────────────────────────────────
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navyLight = Color(0xFFEFF6FF);
  static const Color _accent = Color(0xFF3B82F6);

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _isPlaying = state == PlayerState.playing);
      }
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  // ── Video Picker ───────────────────────────────────────────────────────────
  Future<void> _pickVideo(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 2),
      );
      if (picked == null) return;
      final size = await picked.length();
      setState(() {
        _selectedVideo = picked;
        _videoFileSize = size;
        _translatedText = null;
        _reasoning = null;
        _audioBase64 = null;
      });
    } catch (e) {
      _showError('Could not pick video: $e');
    }
  }

  // ── Translation Request ────────────────────────────────────────────────────
  Future<void> _translate() async {
    if (_selectedVideo == null) return;

    setState(() {
      _isLoading = true;
      _translatedText = null;
      _reasoning = null;
      _audioBase64 = null;
    });

    try {
      final uri = Uri.parse('${AppConfig.translatorBaseUrl}/analyze');
      final request = http.MultipartRequest('POST', uri);

      request.fields['language'] = _language;

      // Read video as bytes — works on both web and native
      final Uint8List videoBytes = await _selectedVideo!.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'video',
          videoBytes,
          filename: _selectedVideo!.name,
        ),
      );

      final streamed = await request.send().timeout(
        const Duration(minutes: 3),
        onTimeout: () => throw Exception(
            'Request timed out. Make sure the backend is running on port 8008.'),
      );
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          _translatedText = data['translated_text'] as String?;
          _reasoning = data['reasoning'] as String?;
          _audioBase64 = data['audio_base64'] as String?;
        });
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        _showError(body['error']?.toString() ??
            'Backend error ${response.statusCode}');
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Audio Playback ─────────────────────────────────────────────────────────
  Future<void> _toggleAudio() async {
    if (_audioBase64 == null) return;

    if (_isPlaying) {
      await _audioPlayer.stop();
      return;
    }

    try {
      // Decode base64 → bytes — works on web and native without dart:io
      final Uint8List audioBytes = base64Decode(_audioBase64!);
      await _audioPlayer.play(BytesSource(audioBytes));
    } catch (e) {
      _showError('Could not play audio: $e');
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.nunito()),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Sign Language Translator',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildLanguageToggle(),
              const SizedBox(height: 20),
              _buildVideoPicker(),
              const SizedBox(height: 20),
              _buildTranslateButton(),
              if (_isLoading) ...[
                const SizedBox(height: 24),
                _buildLoadingState(),
              ],
              if (_translatedText != null) ...[
                const SizedBox(height: 24),
                _buildResultSection(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── Language Toggle ────────────────────────────────────────────────────────
  Widget _buildLanguageToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Output Language',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _LanguageChip(
                label: 'English',
                icon: LucideIcons.globe,
                selected: _language == 'English',
                onTap: () => setState(() => _language = 'English'),
              ),
              const SizedBox(width: 12),
              _LanguageChip(
                label: 'Urdu',
                icon: LucideIcons.messageSquare,
                selected: _language == 'Urdu',
                onTap: () => setState(() => _language = 'Urdu'),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0);
  }

  // ── Video Picker Section ───────────────────────────────────────────────────
  Widget _buildVideoPicker() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          if (_selectedVideo == null)
            _buildEmptyVideoState()
          else
            _buildSelectedVideoInfo(),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: _PickerButton(
                    icon: LucideIcons.video,
                    label: 'Record Video',
                    onTap: () => _pickVideo(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PickerButton(
                    icon: LucideIcons.folderOpen,
                    label: 'From Gallery',
                    onTap: () => _pickVideo(ImageSource.gallery),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms, delay: 100.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildEmptyVideoState() {
    return Container(
      height: 160,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _navyLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.video, size: 40, color: _accent.withValues(alpha: 0.6)),
          const SizedBox(height: 10),
          Text(
            'No video selected',
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          Text(
            'Record or pick a sign language video',
            style: GoogleFonts.nunito(
                fontSize: 12, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedVideoInfo() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _navyLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(LucideIcons.fileVideo, color: _accent, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedVideo!.name,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _formatFileSize(_videoFileSize),
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.x, size: 18, color: Colors.grey),
            onPressed: () => setState(() {
              _selectedVideo = null;
              _videoFileSize = 0;
            }),
          ),
        ],
      ),
    );
  }

  // ── Translate Button ───────────────────────────────────────────────────────
  Widget _buildTranslateButton() {
    final bool canTranslate = _selectedVideo != null && !_isLoading;

    return SizedBox(
      height: 52,
      child: ElevatedButton.icon(
        onPressed: canTranslate ? _translate : null,
        icon: const Icon(LucideIcons.languages, size: 20),
        label: Text(
          'Translate Sign Language',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade200,
          disabledForegroundColor: Colors.grey.shade400,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: canTranslate ? 2 : 0,
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: 200.ms);
  }

  // ── Loading State ──────────────────────────────────────────────────────────
  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(color: _navy, strokeWidth: 3),
          const SizedBox(height: 16),
          Text(
            'Analyzing sign language...',
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Powered by Gemini AI · This may take a moment',
            style: GoogleFonts.nunito(
              fontSize: 12,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  // ── Result Section ─────────────────────────────────────────────────────────
  Widget _buildResultSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Translation Result',
          style: GoogleFonts.nunito(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ).animate().fadeIn(duration: 300.ms),
        const SizedBox(height: 12),
        _buildTranslatedTextCard(),
        const SizedBox(height: 12),
        if (_audioBase64 != null) _buildAudioCard(),
        if (_audioBase64 != null) const SizedBox(height: 12),
        if (_reasoning != null && _reasoning!.isNotEmpty)
          _buildReasoningCard(),
      ],
    );
  }

  Widget _buildTranslatedTextCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _accent.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _navyLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(LucideIcons.messageCircle,
                    color: _navy, size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                'Translated Text',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600,
                  letterSpacing: 0.3,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _navyLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _language,
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _translatedText ?? '',
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.4,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildAudioCard() {
    return GestureDetector(
      onTap: _toggleAudio,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _isPlaying ? _navy : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isPlaying ? _navy : _accent.withValues(alpha: 0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _isPlaying
                    ? Colors.white.withValues(alpha: 0.15)
                    : _navyLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? LucideIcons.square : LucideIcons.play,
                color: _isPlaying ? Colors.white : _navy,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isPlaying ? 'Playing Audio...' : 'Play Audio Translation',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: _isPlaying ? Colors.white : Colors.black87,
                    ),
                  ),
                  Text(
                    'Tap to ${_isPlaying ? "stop" : "listen"} in $_language',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: _isPlaying
                          ? Colors.white.withValues(alpha: 0.7)
                          : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              LucideIcons.volume2,
              color: _isPlaying
                  ? Colors.white.withValues(alpha: 0.7)
                  : Colors.grey.shade400,
              size: 18,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 100.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildReasoningCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () =>
                setState(() => _showReasoning = !_showReasoning),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(LucideIcons.brain, size: 18, color: _navy),
                  const SizedBox(width: 8),
                  Text(
                    'AI Reasoning',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: _navy,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _showReasoning
                        ? LucideIcons.chevronUp
                        : LucideIcons.chevronDown,
                    size: 18,
                    color: Colors.grey.shade500,
                  ),
                ],
              ),
            ),
          ),
          if (_showReasoning) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _reasoning ?? '',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }
}

// ── Helper Widgets ─────────────────────────────────────────────────────────────

class _LanguageChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF1E3A8A)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? const Color(0xFF1E3A8A)
                : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : Colors.grey.shade600,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: selected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: GoogleFonts.nunito(
            fontWeight: FontWeight.w600, fontSize: 13),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        foregroundColor: const Color(0xFF1E3A8A),
        side: const BorderSide(color: Color(0xFF1E3A8A)),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
