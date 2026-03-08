import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/feature_instructor_screen.dart';
import 'package:mutemate/screens/signbuddy_ai_screen.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mutemate/services/face_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/shop_service.dart';
import 'package:mutemate/services/signbuddy_service.dart';
import 'package:mutemate/config/app_config.dart';
import 'package:mutemate/models/user_model.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/widgets/avatar_renderer.dart';
import 'package:lucide_icons/lucide_icons.dart';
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
    // Professional Design System - Strict Adherence
    final Color navyBluePrimary = const Color(0xFF1E3A8A);

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(
          'Parent Dashboard',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 20),
        ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1, end: 0),
        backgroundColor: navyBluePrimary,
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
                _buildNavigationButtons(context, navyBluePrimary)
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 400.ms)
                    .slideY(begin: 0.1, end: 0),
              ],
            ),
    );
  }

  // --- Widget Builders ---

  Widget _buildProfileSummary(BuildContext context) {
    final childDisplayName = _child != null 
        ? "${_child!.name}'s Progress" 
        : "Child's Progress";
    
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E3A8A), // Solid navy blue
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20.0),
      child: Row(
        children: [
          // Child's actual avatar (linked)
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 3,
              ),
            ),
            child: ProfileAvatar(
              avatarIcon: _childAvatar?.avatarDetails?.avatarIcon ?? 'avatar_hero',
              skinTone: _childAvatar?.skinTone ?? 1,
              equippedItems: _childEquippedItems,
              fluttermojiData: _childAvatar?.fluttermojiData,
              characterImagePath: _childSelectedCharacter?.characterDetails?.assetPath,
              size: 80,
            ),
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
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _child != null 
                      ? "Linked child: ${_child!.name}"
                      : "No child linked",
                  style: GoogleFonts.nunito(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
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
            icon: LucideIcons.checkCircle,
            color: const Color(0xFF10B981), // Green
            delay: 0,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _StatCard(
            label: 'Average Score',
            value: '85%',
            icon: LucideIcons.star,
            color: const Color(0xFFFBBF24), // Gold
            delay: 100,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyReport(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Report',
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E3A8A),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _buildIconContainer(LucideIcons.bookOpen),
            title: Text(
              '5 lessons completed this week',
              style: GoogleFonts.nunito(
                fontSize: 15,
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _buildIconContainer(LucideIcons.award),
            title: Text(
              '2 new badges earned',
              style: GoogleFonts.nunito(
                fontSize: 15,
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _buildIconContainer(LucideIcons.trendingUp),
            title: Text(
              'Improved accuracy by 15%',
              style: GoogleFonts.nunito(
                fontSize: 15,
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconContainer(IconData icon) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE), // Sky blue
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        color: const Color(0xFF1E3A8A), // Navy blue
        size: 24,
      ),
    );
  }

  Widget _buildNavigationButtons(BuildContext context, Color primaryColor) {
    return Column(
      children: [
        // Primary Button - Solid Navy Blue
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(LucideIcons.barChart2, size: 20),
            label: const Text('View Detailed Report'),
            onPressed: () { /* TODO: Navigate to Detailed Report Screen */ },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: GoogleFonts.nunito(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(LucideIcons.hand, size: 20),
                label: const Text('Learn Signs'),
                onPressed: () { /* TODO: Navigate to Parent Learning Center */ },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: Colors.white,
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(LucideIcons.languages, size: 20),
                label: const Text('Translator'),
                onPressed: () {
                  Navigator.pushNamed(context, FeatureInstructorScreen.routeName);
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: Colors.white,
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // AI Assistant Button - Premium White with Gold Border
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(LucideIcons.sparkles, size: 20),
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
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFFFBBF24),
              side: const BorderSide(
                color: Color(0xFFFBBF24),
                width: 2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: GoogleFonts.nunito(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Reset Face Data — allows parent to clear child's enrolled face
        // so the child re-enrolls on next login
        if (_child != null)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(LucideIcons.scanFace, size: 20),
              label: const Text('Reset Child\'s Face Data'),
              onPressed: () => _confirmResetFaceData(context, primaryColor),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: Colors.white,
                foregroundColor: Colors.red.shade600,
                side: BorderSide(color: Colors.red.shade300, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmResetFaceData(
      BuildContext context, Color primaryColor) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Reset Face Data?',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        content: Text(
          '${_child!.name ?? "Your child"}\'s saved face will be deleted. '
          'They will re-capture their face the next time they log in.',
          style: GoogleFonts.nunito(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: GoogleFonts.nunito(color: Colors.grey.shade600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Reset', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final success = await FaceService.deleteEnrollment(_child!.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Face data cleared. ${_child!.name ?? "Child"} will re-enroll on next login.'
              : 'Failed to reset face data. Please try again.',
        ),
        backgroundColor: success ? Colors.green : Colors.red,
        duration: const Duration(seconds: 3),
      ),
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
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32), // Direct icon, no background
          const SizedBox(height: 16),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: Colors.grey.shade800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.nunito(
              color: Colors.grey.shade600,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: delay.ms).slideY(begin: 0.1, end: 0);
  }
}