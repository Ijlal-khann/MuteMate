import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/practice_word_screen.dart';

class SignPracticeScreen extends StatefulWidget {
  static const String routeName = '/sign-practice';
  const SignPracticeScreen({super.key});

  @override
  State<SignPracticeScreen> createState() => _SignPracticeScreenState();
}

class _SignPracticeScreenState extends State<SignPracticeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // One-handed dynamic signs (13): from config.py ONE_HAND_CLASSES that
  // also have a video in assets/instructor/.
  static const List<_SignEntry> _oneHandSigns = [
    _SignEntry('hello',    'Hello',     Icons.waving_hand_rounded),
    _SignEntry('i',        'I / Me',    Icons.person_rounded),
    _SignEntry('you',      'You',       Icons.person_pin_rounded),
    _SignEntry('yes',      'Yes',       Icons.check_circle_rounded),
    _SignEntry('no',       'No',        Icons.cancel_rounded),
    _SignEntry('thank_you','Thank You', Icons.favorite_rounded),
    _SignEntry('sorry',    'Sorry',     Icons.volunteer_activism_rounded),
    _SignEntry('drink',    'Drink',     Icons.local_drink_rounded),
    _SignEntry('sleep',    'Sleep',     Icons.bedtime_rounded),
    _SignEntry('water',    'Water',     Icons.water_drop_rounded),
    _SignEntry('home',     'Home',      Icons.home_rounded),
    _SignEntry('mom',      'Mom',       Icons.family_restroom_rounded),
    _SignEntry('dad',      'Dad',       Icons.man_rounded),
  ];

  // Two-handed dynamic signs (6): from config.py TWO_HAND_CLASSES that
  // also have a video in assets/instructor/.
  static const List<_SignEntry> _twoHandSigns = [
    _SignEntry('want',   'Want',   Icons.volunteer_activism_rounded),
    _SignEntry('stop',   'Stop',   Icons.stop_circle_rounded),
    _SignEntry('help',   'Help',   Icons.handshake_rounded),
    _SignEntry('play',   'Play',   Icons.sports_esports_rounded),
    _SignEntry('go',     'Go',     Icons.directions_run_rounded),
    _SignEntry('school', 'School', Icons.school_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        title: Text(
          'Sign Practice',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle:
              GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(
              icon: Icon(Icons.back_hand_rounded),
              text: 'One-Hand Signs (13)',
            ),
            Tab(
              icon: Icon(Icons.front_hand_rounded),
              text: 'Two-Hand Signs (6)',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _SignGrid(signs: _oneHandSigns, mode: '1-hand'),
          _SignGrid(signs: _twoHandSigns, mode: '2-hand'),
        ],
      ),
    );
  }
}

// ─── Entry model ────────────────────────────────────────────────────────────

class _SignEntry {
  final String word;
  final String label;
  final IconData icon;
  const _SignEntry(this.word, this.label, this.icon);
}

// ─── Grid widget ─────────────────────────────────────────────────────────────

class _SignGrid extends StatelessWidget {
  final List<_SignEntry> signs;
  final String mode;
  const _SignGrid({required this.signs, required this.mode, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Text(
            mode == '1-hand'
                ? 'Practice these signs using one hand. '
                    'Watch the video, then try 3 times to earn a pass!'
                : 'Practice these signs using BOTH hands. '
                    'Watch the video, then try 3 times to earn a pass!',
            style: GoogleFonts.nunito(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: signs.length,
            itemBuilder: (context, i) {
              final entry = signs[i];
              return _WordCard(entry: entry, mode: mode);
            },
          ),
        ),
      ],
    );
  }
}

// ─── Word card ───────────────────────────────────────────────────────────────

class _WordCard extends StatelessWidget {
  final _SignEntry entry;
  final String mode;
  const _WordCard({required this.entry, required this.mode, super.key});

  @override
  Widget build(BuildContext context) {
    final color =
        mode == '1-hand' ? Colors.blue.shade700 : Colors.purple.shade600;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      shadowColor: color.withValues(alpha: 0.2),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                PracticeWordScreen(word: entry.word, mode: mode),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(entry.icon, color: color, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                entry.label,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  mode == '1-hand' ? '1 Hand' : '2 Hands',
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
