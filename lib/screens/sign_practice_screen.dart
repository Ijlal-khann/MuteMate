import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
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

  // One-handed dynamic signs (13)
  static const List<_SignEntry> _oneHandSigns = [
    _SignEntry('hello',    'Hello',     Icons.waving_hand_rounded, Color(0xFF4A90E2)),
    _SignEntry('i',        'I / Me',    Icons.person_rounded, Color(0xFF66BB6A)),
    _SignEntry('you',      'You',       Icons.person_pin_rounded, Color(0xFFFF9800)),
    _SignEntry('yes',      'Yes',       Icons.check_circle_rounded, Color(0xFF4CAF50)),
    _SignEntry('no',       'No',        Icons.cancel_rounded, Color(0xFFF44336)),
    _SignEntry('thank_you','Thank You', Icons.favorite_rounded, Color(0xFFE91E63)),
    _SignEntry('sorry',    'Sorry',     Icons.volunteer_activism_rounded, Color(0xFF9C27B0)),
    _SignEntry('drink',    'Drink',     Icons.local_drink_rounded, Color(0xFF03A9F4)),
    _SignEntry('sleep',    'Sleep',     Icons.bedtime_rounded, Color(0xFF3F51B5)),
    _SignEntry('water',    'Water',     Icons.water_drop_rounded, Color(0xFF00BCD4)),
    _SignEntry('home',     'Home',      Icons.home_rounded, Color(0xFF795548)),
    _SignEntry('mom',      'Mom',       Icons.family_restroom_rounded, Color(0xFFFF4081)),
    _SignEntry('dad',      'Dad',       Icons.man_rounded, Color(0xFF3F51B5)),
  ];

  // Two-handed dynamic signs (6)
  static const List<_SignEntry> _twoHandSigns = [
    _SignEntry('want',   'Want',   Icons.volunteer_activism_rounded, Color(0xFFE91E63)),
    _SignEntry('stop',   'Stop',   Icons.stop_circle_rounded, Color(0xFFF44336)),
    _SignEntry('help',   'Help',   Icons.handshake_rounded, Color(0xFF4CAF50)),
    _SignEntry('play',   'Play',   Icons.sports_esports_rounded, Color(0xFFFF9800)),
    _SignEntry('go',     'Go',     Icons.directions_run_rounded, Color(0xFF4A90E2)),
    _SignEntry('school', 'School', Icons.school_rounded, Color(0xFF673AB7)),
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
              right: -30,
              child: Opacity(
                opacity: 0.12,
                child: Image.asset('assets/dashboard/fox_mascot.png', width: 160),
              ),
            ),
            Positioned(
              bottom: 80,
              left: -40,
              child: Opacity(
                opacity: 0.12,
                child: Image.asset('assets/dashboard/robot_mascot.png', width: 180),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  // Playful Title
                  Center(
                    child: Text(
                      'Sign Instructor',
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF2C3E50),
                      ),
                    ),
                  ).animate().fadeIn().scale(duration: 400.ms, curve: Curves.easeOutBack),
                  
                  const SizedBox(height: 20),

                  // Custom Tab Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15),
                        ],
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicator: BoxDecoration(
                          borderRadius: BorderRadius.circular(25),
                          color: const Color(0xFF4A90E2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4A90E2).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.grey.shade600,
                        labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 13),
                        tabs: const [
                          Tab(text: '1-Hand Signs'),
                          Tab(text: '2-Hand Signs'),
                        ],
                      ),
                    ),
                  ),

                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _SignGrid(signs: _oneHandSigns, mode: '1-hand'),
                        _SignGrid(signs: _twoHandSigns, mode: '2-hand'),
                      ],
                    ),
                  ),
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
}

class _SignEntry {
  final String word;
  final String label;
  final IconData icon;
  final Color color;
  const _SignEntry(this.word, this.label, this.icon, this.color);
}

class _SignGrid extends StatelessWidget {
  final List<_SignEntry> signs;
  final String mode;
  const _SignGrid({required this.signs, required this.mode});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 24, 30, 10),
          child: Text(
            mode == '1-hand'
                ? 'Magic words using just one hand! ✨'
                : 'Super signs using BOTH your hands! 👐',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
            ),
            itemCount: signs.length,
            itemBuilder: (context, i) {
              final entry = signs[i];
              return _MagicWordCard(entry: entry, mode: mode)
                  .animate()
                  .fadeIn(delay: (i * 50).ms)
                  .scale(delay: (i * 50).ms, curve: Curves.easeOutBack);
            },
          ),
        ),
      ],
    );
  }
}

class _MagicWordCard extends StatelessWidget {
  final _SignEntry entry;
  final String mode;
  const _MagicWordCard({required this.entry, required this.mode});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: entry.color.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PracticeWordScreen(word: entry.word, mode: mode),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [entry.color, entry.color.withOpacity(0.7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: entry.color.withOpacity(0.4),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(entry.icon, color: Colors.white, size: 30),
                ),
                const SizedBox(height: 12),
                Text(
                  entry.label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: const Color(0xFF2C3E50),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
