import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mutemate/screens/lecture_video_screen.dart';
import 'package:mutemate/screens/quiz_screen.dart';

class FeatureLectureScreen extends StatelessWidget {
  static const String routeName = '/feature-lecture';
  const FeatureLectureScreen({super.key});

  // ── Lecture data ────────────────────────────────────────────────────────────

  static const List<_LectureItem> _alphabetLectures = [
    _LectureItem(
      id: '1a',
      title: 'Lecture 1A: Alphabets A–E',
      subtitle: 'Signs for letters A, B, C, D, E',
      assetPath: 'assets/lectures/lecture_1a.mp4',
      color: Color(0xFF3B82F6),
    ),
    _LectureItem(
      id: '1b',
      title: 'Lecture 1B: Alphabets F–J',
      subtitle: 'Signs for letters F, G, H, I, J',
      assetPath: 'assets/lectures/lecture_1b.mp4',
      color: Color(0xFF6366F1),
    ),
    _LectureItem(
      id: '1c',
      title: 'Lecture 1C: Alphabets K–O',
      subtitle: 'Signs for letters K, L, M, N, O',
      assetPath: 'assets/lectures/lecture_1c.mp4',
      color: Color(0xFF8B5CF6),
    ),
    _LectureItem(
      id: '1d',
      title: 'Lecture 1D: Alphabets P–T',
      subtitle: 'Signs for letters P, Q, R, S, T',
      assetPath: 'assets/lectures/lecture_1d.mp4',
      color: Color(0xFFEC4899),
    ),
    _LectureItem(
      id: '1e',
      title: 'Lecture 1E: Alphabets U–Z',
      subtitle: 'Signs for letters U, V, W, X, Y, Z',
      assetPath: 'assets/lectures/lecture_1e.mp4',
      color: Color(0xFFF43F5E),
    ),
  ];

  static const List<_LectureItem> _numberLectures = [
    _LectureItem(
      id: '2a',
      title: 'Lecture 2A: Numbers 0–5',
      subtitle: 'Signs for numbers 0, 1, 2, 3, 4, 5',
      assetPath: 'assets/lectures/lecture_2a.mp4',
      color: Color(0xFF10B981),
    ),
    _LectureItem(
      id: '2b',
      title: 'Lecture 2B: Numbers 6–10',
      subtitle: 'Signs for numbers 6, 7, 8, 9, 10',
      assetPath: 'assets/lectures/lecture_2b.mp4',
      color: Color(0xFF059669),
    ),
  ];

  // ── Colors ──────────────────────────────────────────────────────────────────
  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navyLight = Color(0xFFEFF6FF);

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'ASL Lectures',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          // ── Section 1: Alphabets ───────────────────────────────────────────
          _SectionHeader(
            icon: LucideIcons.type,
            title: 'Section 1: ASL Alphabets',
            description: 'Learn to sign all 26 letters of the English alphabet',
            color: _navy,
          ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),

          const SizedBox(height: 8),

          ..._alphabetLectures.asMap().entries.map((entry) {
            final i = entry.key;
            final lecture = entry.value;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: _LectureCard(
                lecture: lecture,
                index: i + 1,
                onTap: () => _openVideo(context, lecture),
              )
                  .animate()
                  .fadeIn(duration: 300.ms, delay: (100 + i * 60).ms)
                  .slideX(begin: 0.05, end: 0),
            );
          }),

          const SizedBox(height: 12),

          // Alphabets quiz button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _QuizButton(
              label: 'Take Alphabets Quiz',
              onTap: () => Navigator.pushNamed(
                context,
                QuizScreen.routeName,
                arguments: const QuizArgs(mode: QuizMode.letters),
              ),
            ).animate().fadeIn(duration: 300.ms, delay: 400.ms),
          ),

          const SizedBox(height: 28),

          // ── Section 2: Numbers ─────────────────────────────────────────────
          _SectionHeader(
            icon: LucideIcons.hash,
            title: 'Section 2: ASL Numbers',
            description: 'Learn to sign numbers 0 through 10',
            color: const Color(0xFF065F46),
          ).animate().fadeIn(duration: 300.ms, delay: 200.ms).slideY(begin: 0.1, end: 0),

          const SizedBox(height: 8),

          ..._numberLectures.asMap().entries.map((entry) {
            final i = entry.key;
            final lecture = entry.value;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: _LectureCard(
                lecture: lecture,
                index: i + 1,
                onTap: () => _openVideo(context, lecture),
              )
                  .animate()
                  .fadeIn(duration: 300.ms, delay: (500 + i * 60).ms)
                  .slideX(begin: 0.05, end: 0),
            );
          }),

          const SizedBox(height: 12),

          // Numbers quiz button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _QuizButton(
              label: 'Take Numbers Quiz',
              onTap: () => Navigator.pushNamed(
                context,
                QuizScreen.routeName,
                arguments: const QuizArgs(mode: QuizMode.digits),
              ),
            ).animate().fadeIn(duration: 300.ms, delay: 650.ms),
          ),

          const SizedBox(height: 32),

          // Info banner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _navyLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _navy.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.info, size: 18, color: _navy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Watch each lecture fully before taking the quiz. '
                      'The quiz uses face verification and awards gems on completion.',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: _navy,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms, delay: 700.ms),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _openVideo(BuildContext context, _LectureItem lecture) {
    Navigator.pushNamed(
      context,
      LectureVideoScreen.routeName,
      arguments: {
        'path': lecture.assetPath,
        'title': lecture.title,
        'subtitle': lecture.subtitle,
      },
    );
  }
}

// ── Data model ─────────────────────────────────────────────────────────────────

class _LectureItem {
  final String id;
  final String title;
  final String subtitle;
  final String assetPath;
  final Color color;

  const _LectureItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.color,
  });
}

// ── Section Header ─────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Lecture Card ───────────────────────────────────────────────────────────────

class _LectureCard extends StatelessWidget {
  final _LectureItem lecture;
  final int index;
  final VoidCallback onTap;

  const _LectureCard({
    required this.lecture,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      shadowColor: lecture.color.withValues(alpha: 0.15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Numbered circle with lecture color
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: lecture.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      LucideIcons.playCircle,
                      color: lecture.color,
                      size: 28,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Title + subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lecture.title,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      lecture.subtitle,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Tap indicator
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: lecture.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  LucideIcons.chevronRight,
                  color: lecture.color,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Quiz Button ────────────────────────────────────────────────────────────────

class _QuizButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuizButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(LucideIcons.clipboardCheck, size: 18),
        label: Text(
          label,
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          foregroundColor: const Color(0xFF1E3A8A),
          side: const BorderSide(color: Color(0xFF1E3A8A), width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
