import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/feature_instructor_screen.dart';
import 'package:mutemate/screens/signbuddy_ai_screen.dart';
import 'package:mutemate/widgets/animated_card.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/shop_service.dart';
import 'package:mutemate/services/signbuddy_service.dart';
import 'package:mutemate/config/app_config.dart';
import 'package:mutemate/models/user_model.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/widgets/avatar_renderer.dart';
import 'package:mutemate/screens/signbuddy_chat_screen.dart';

class ParentDashboardScreen extends StatefulWidget {
  static const String routeName = '/parent-dashboard';
  const ParentDashboardScreen({super.key});

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  UserModel? _child;
  UserAvatarModel? _childAvatar;
  List<EquippedItemModel> _childEquippedItems = [];
  UserCharacterModel? _childSelectedCharacter;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChildData();
  }

  Future<void> _loadChildData() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Get children for this parent
      final children = await SupabaseService.getChildrenForParent(user.id);
      
      if (children.isNotEmpty) {
        final child = children.first; // Get the first child
        
        // Load child's avatar data
        final childAvatar = await AvatarService.getUserAvatar(child.id);
        final childEquipped = await ShopService.getUserEquippedItems(child.id);
        final selectedCharacter = await AvatarService.getSelectedCharacter(child.id);
        
        setState(() {
          _child = child;
          _childAvatar = childAvatar;
          _childEquippedItems = childEquipped;
          _childSelectedCharacter = selectedCharacter;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading child data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Professional color palette
    final Color primaryColor = Colors.indigo.shade700;
    final Color lightBgColor = const Color(0xFFF5F5F7); // A clean, professional light grey

    return Scaffold(
      backgroundColor: lightBgColor,
      appBar: AppBar(
        title: Text(
          'Parent Dashboard',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 20),
        ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1, end: 0),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: ResponsiveHelper.responsivePadding(context),
              children: [
                _buildProfileSummary(context)
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 100.ms)
                    .slideY(begin: 0.1, end: 0),
                const SizedBox(height: 24),
                _buildStatCards()
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 200.ms)
                    .slideY(begin: 0.1, end: 0),
                const SizedBox(height: 24),
                _buildWeeklyReport(context)
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 300.ms)
                    .slideY(begin: 0.1, end: 0),
                const SizedBox(height: 24),
                _buildNavigationButtons(context, primaryColor)
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 400.ms)
                    .slideY(begin: 0.1, end: 0),
              ],
            ),
    );
  }

  // --- Widget Builders ---

  Widget _buildProfileSummary(BuildContext context) {
    final childName = _child?.name ?? 'Child';
    final childDisplayName = _child != null 
        ? "${_child!.name}'s Progress" 
        : "Child's Progress";
    
    return AnimatedCard(
      isPlayful: false,
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      padding: ResponsiveHelper.responsivePadding(context),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
      child: Container(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Row(
          children: [
            // Child Avatar
            ProfileAvatar(
              avatarIcon: _childAvatar?.avatarDetails?.avatarIcon ?? 'avatar_hero',
              skinTone: _childAvatar?.skinTone ?? 1,
              equippedItems: _childEquippedItems,
              fluttermojiData: _childAvatar?.fluttermojiData,
              characterImagePath: _childSelectedCharacter?.characterDetails?.assetPath,
              size: 80,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    childDisplayName,
                    style: GoogleFonts.nunito(
                      fontSize: 20, 
                      fontWeight: FontWeight.bold, 
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _child != null 
                        ? "Child: ${_child!.name}"
                        : "No child linked",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCards() {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Lessons Completed',
            value: '12',
            icon: Icons.check_circle_outline,
            color: Colors.green,
            delay: 0,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _StatCard(
            label: 'Average Score',
            value: '85%',
            icon: Icons.star_border,
            color: Colors.orange,
            delay: 100,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyReport(BuildContext context) {
    return AnimatedCard(
      isPlayful: false,
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(20.0),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Report',
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
          const Divider(height: 24),
          _buildReportItem(
            icon: Icons.menu_book,
            text: '5 lessons completed this week',
            color: Colors.blue.shade700,
          ),
          const SizedBox(height: 16),
          _buildReportItem(
            icon: Icons.military_tech,
            text: '2 new badges earned',
            color: Colors.amber.shade800,
          ),
          const SizedBox(height: 16),
          _buildReportItem(
            icon: Icons.trending_up,
            text: 'Improved accuracy by 15%',
            color: Colors.green.shade700,
          ),
        ],
      ),
    );
  }

  Widget _buildReportItem({required IconData icon, required String text, required Color color}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.nunito(
              fontSize: 15,
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationButtons(BuildContext context, Color primaryColor) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.bar_chart, size: 20),
            label: const Text('View Detailed Report'),
            onPressed: () { /* TODO: Navigate to Detailed Report Screen */ },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.waving_hand_outlined, size: 20),
                label: const Text('Learn Signs'),
                onPressed: () { /* TODO: Navigate to Parent Learning Center */ },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.translate_rounded, size: 20),
                label: const Text('Translator'),
                onPressed: () {
                  Navigator.pushNamed(context, FeatureInstructorScreen.routeName);
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Button for the AI Assistant
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.smart_toy_outlined, size: 20),
            label: const Text('SignBuddy AI Assistant'),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => DraggableScrollableSheet(
                  initialChildSize: 0.9,
                  maxChildSize: 0.95,
                  minChildSize: 0.5,
                  builder: (context, scrollController) => Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      child: SignBuddyChatScreen(
                        signBuddyService: SignBuddyService(
                          supabaseUrl: AppConfig.activeUrl,
                          supabaseAnonKey: AppConfig.useLocalFunctions ? null : AppConfig.supabaseAnonKey,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: primaryColor.withOpacity(0.15),
              foregroundColor: primaryColor,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final int delay;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.delay = 0,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedCard(
      isPlayful: false,
      delayMs: delay,
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      padding: ResponsiveHelper.responsivePadding(context),
      boxShadow: [
        BoxShadow(
          color: color.withOpacity(0.1),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.nunito(
                color: Colors.grey.shade600,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}