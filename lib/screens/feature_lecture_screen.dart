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
  static const Color _mint = Color(0xFFE8F5E9);
  static const Color _skyBlue = Color(0xFFE3F2FD);
  static const Color _accentBlue = Color(0xFF4A90E2);
  static const Color _accentGreen = Color(0xFF66BB6A);

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF0F9FF), Color(0xFFE0F2F1), Color(0xFFFFF9C4)],
          ),
        ),
        child: Stack(
          children: [
            // Floating Decorative Mascots
            Positioned(
              top: 100,
              right: -20,
              child: Opacity(
                opacity: 0.15,
                child: Image.asset('assets/dashboard/fox_mascot.png', width: 150),
              ),
            ),
            Positioned(
              bottom: 100,
              left: -30,
              child: Opacity(
                opacity: 0.15,
                child: Image.asset('assets/dashboard/robot_mascot.png', width: 180),
              ),
            ),

            SafeArea(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                children: [
                  // Playful Title
                  Center(
                    child: Text(
                      'Ready to Learn?',
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF2C3E50),
                      ),
                    ),
                  ).animate().fadeIn().scale(duration: 400.ms, curve: Curves.easeOutBack),
                  
                  const SizedBox(height: 24),

                  // ── Section 1: Alphabets ───────────────────────────────────────────
                  _ChildFriendlyHeader(
                    title: '🔠 Magic Alphabets',
                    color: _accentBlue,
                  ).animate().slideX(begin: -0.1, end: 0, duration: 400.ms),

                  const SizedBox(height: 12),

                  ..._alphabetLectures.asMap().entries.map((entry) {
                    final i = entry.key;
                    final lecture = entry.value;
                    return _BubbleLectureCard(
                      lecture: lecture,
                      index: i + 1,
                      onTap: () => _openVideo(context, lecture),
                    ).animate().fadeIn(delay: (i * 100).ms).slideX(begin: 0.05, end: 0);
                  }),

                  const SizedBox(height: 16),

                  // Alphabets quiz button
                  _PrettyQuizButton(
                    label: 'Start Alphabet Quiz! 🏆',
                    color: _accentBlue,
                    onTap: () => Navigator.pushNamed(
                      context,
                      QuizScreen.routeName,
                      arguments: const QuizArgs(mode: QuizMode.letters),
                    ),
                  ).animate().shimmer(delay: 1.seconds, duration: 2.seconds),

                  const SizedBox(height: 40),

                  // ── Section 2: Numbers ─────────────────────────────────────────────
                  _ChildFriendlyHeader(
                    title: '🔢 Super Numbers',
                    color: _accentGreen,
                  ).animate().slideX(begin: -0.1, end: 0, duration: 400.ms),

                  const SizedBox(height: 12),

                  ..._numberLectures.asMap().entries.map((entry) {
                    final i = entry.key;
                    final lecture = entry.value;
                    return _BubbleLectureCard(
                      lecture: lecture,
                      index: i + 1,
                      onTap: () => _openVideo(context, lecture),
                    ).animate().fadeIn(delay: (i * 100).ms).slideX(begin: 0.05, end: 0);
                  }),

                  const SizedBox(height: 16),

                  // Numbers quiz button
                  _PrettyQuizButton(
                    label: 'Start Number Quiz! 🏅',
                    color: _accentGreen,
                    onTap: () => Navigator.pushNamed(
                      context,
                      QuizScreen.routeName,
                      arguments: const QuizArgs(mode: QuizMode.digits),
                    ),
                  ).animate().shimmer(delay: 1.5.seconds, duration: 2.seconds),

                  const SizedBox(height: 40),
                ],
              ),
            ),
            
            // Custom Back Button
            Positioned(
              top: 40,
              left: 16,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF2C3E50)),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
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

// ── Components ─────────────────────────────────────────────────────────────────

class _ChildFriendlyHeader extends StatelessWidget {
  final String title;
  final Color color;

  const _ChildFriendlyHeader({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

class _BubbleLectureCard extends StatelessWidget {
  final _LectureItem lecture;
  final int index;
  final VoidCallback onTap;

  const _BubbleLectureCard({
    required this.lecture,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: lecture.color.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Material(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [lecture.color, lecture.color.withOpacity(0.7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: lecture.color.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lecture.title,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: const Color(0xFF2C3E50),
                          ),
                        ),
                        Text(
                          lecture.subtitle,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey, size: 16),
                ],
              ),
            ),
          ),
        ),
      ).animate(onPlay: (c) => c.repeat(reverse: true))
       .moveY(begin: 0, end: -3, duration: 2.seconds, curve: Curves.easeInOut),
    );
  }
}

class _PrettyQuizButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PrettyQuizButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color, color.withOpacity(0.8)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
