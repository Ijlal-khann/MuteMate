import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/utils/responsive_helper.dart';

// --- Dummy Data Models ---
class Badge {
  final String id;
  String name;
  String description; // e.g., "Complete 10 lessons"
  IconData icon;

  Badge({required this.id, required this.name, required this.description, required this.icon});
}

class Rank {
  final String id;
  String title;
  int pointsRequired;

  Rank({required this.id, required this.title, required this.pointsRequired});
}
// --- End of Dummy Data Models ---

class GamificationScreen extends StatefulWidget {
  static const String routeName = '/gamification';
  const GamificationScreen({super.key});

  @override
  State<GamificationScreen> createState() => _GamificationScreenState();
}

class _GamificationScreenState extends State<GamificationScreen> {
  // --- Dummy Data ---
  int _pointsPerLesson = 100;
  int _pointsPerQuiz = 50;

  final List<Badge> _badges = [
    Badge(id: 'b1', name: 'Quick Learner', description: 'Complete your first lesson', icon: Icons.flash_on),
    Badge(id: 'b2', name: 'Perfect Score', description: 'Get 100% on any quiz', icon: Icons.military_tech),
    Badge(id: 'b3', name: 'Bookworm', description: 'Complete 10 lessons', icon: Icons.menu_book),
  ];

  final List<Rank> _ranks = [
    Rank(id: 'r1', title: 'Sign Rookie', pointsRequired: 0),
    Rank(id: 'r2', title: 'Sign Explorer', pointsRequired: 1000),
    Rank(id: 'r3', title: 'Sign Master', pointsRequired: 5000),
  ];
  // --- End of Dummy Data ---

  // Placeholder for Edit Dialog
  void _showEditDialog(String title, String currentValue, Function(String) onSave) {
    final controller = TextEditingController(text: currentValue);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit $title'),
        content: TextField(controller: controller, keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              onSave(controller.text);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF2C3E50);

    return Scaffold(
      backgroundColor: const Color(0xFFECF0F1),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Gamification Settings', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: ResponsiveHelper.responsivePadding(context),
        children: [
          _buildSectionCard(
            title: 'Point Distribution',
            icon: Icons.star_border,
            iconColor: Colors.amber.shade800,
            children: [
              ListTile(
                title: const Text('Points per Lesson Completed'),
                trailing: Text('$_pointsPerLesson', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                onTap: () => _showEditDialog('Points per Lesson', _pointsPerLesson.toString(), (newValue) {
                  setState(() => _pointsPerLesson = int.tryParse(newValue) ?? _pointsPerLesson);
                }),
              ),
              ListTile(
                title: const Text('Points per Correct Quiz Answer'),
                trailing: Text('$_pointsPerQuiz', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                onTap: () => _showEditDialog('Points per Quiz', _pointsPerQuiz.toString(), (newValue) {
                  setState(() => _pointsPerQuiz = int.tryParse(newValue) ?? _pointsPerQuiz);
                }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            title: 'Badge Conditions',
            icon: Icons.military_tech_outlined,
            iconColor: Colors.blue.shade700,
            children: _badges.map((badge) {
              return ListTile(
                leading: Icon(badge.icon),
                title: Text(badge.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(badge.description),
                trailing: const Icon(Icons.edit_outlined, size: 20),
                onTap: () { /* TODO: Implement Edit Badge Dialog */ },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            title: 'User Ranks & Titles',
            icon: Icons.leaderboard_outlined,
            iconColor: Colors.purple.shade600,
            children: _ranks.map((rank) {
              return ListTile(
                title: Text(rank.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Requires ${rank.pointsRequired} points'),
                trailing: const Icon(Icons.edit_outlined, size: 20),
                onTap: () { /* TODO: Implement Edit Rank Dialog */ },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Widget> children,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: iconColor.withOpacity(0.1),
              child: Icon(icon, color: iconColor),
            ),
            title: Text(
              title,
              style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ...children,
        ],
      ),
    );
  }
}