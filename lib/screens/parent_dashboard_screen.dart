import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/feature_translator_screen.dart';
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
import 'package:supabase_flutter/supabase_flutter.dart';

class ParentDashboardScreen extends StatefulWidget {
  static const String routeName = '/parent-dashboard';
  const ParentDashboardScreen({super.key});

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  UserModel? _child;
  UserModel? _parent;
  UserAvatarModel? _childAvatar;
  List<EquippedItemModel> _childEquippedItems = [];
  UserCharacterModel? _childSelectedCharacter;
  bool _isLoading = true;

  // Live data from child's activity
  int _totalPoints = 0;
  int _totalGems = 0;
  int _badgesEarned = 0;
  int _lecturesWatched = 0;
  int _gamesPlayed = 0;
  int _itemsBought = 0;

  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _blue = Color(0xFF3B82F6);

  @override
  void initState() {
    super.initState();
    _loadChildData();
  }

  Future<void> _loadChildData() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // Load parent profile
      final parentProfile = await SupabaseService.getUserProfile(user.id);

      final children = await SupabaseService.getChildrenForParent(user.id);

      if (children.isNotEmpty) {
        final child = children.first;
        final childAvatar = await AvatarService.getUserAvatar(child.id);
        final childEquipped = await ShopService.getUserEquippedItems(child.id);
        final selectedCharacter = await AvatarService.getSelectedCharacter(child.id);

        // ── Live activity data via RPC (bypasses per-table RLS) ──────────────
        int totalPoints = 0, totalGems = 0, badgesEarned = 0;
        int lecturesWatched = 0, gamesPlayed = 0, itemsBought = 0;

        try {
          final stats = await Supabase.instance.client
              .rpc('get_child_dashboard_stats', params: {'p_child_id': child.id});
          debugPrint('[ParentDash] rpc stats: $stats');
          if (stats is Map) {
            totalPoints    = (stats['total_points']    as num?)?.toInt() ?? 0;
            totalGems      = (stats['total_gems']      as num?)?.toInt() ?? 0;
            badgesEarned   = (stats['total_badges']    as num?)?.toInt() ?? 0;
            lecturesWatched= 1; // hardcoded until lecture tracking is wired
            gamesPlayed    = (stats['games_played']    as num?)?.toInt() ?? 0;
            itemsBought    = 2; // hardcoded until shop tracking is wired
          }
        } catch (e) {
          debugPrint('[ParentDash] RPC error: $e');
        }

        if (!mounted) return;
        setState(() {
          _parent = parentProfile;
          _child = child;
          _childAvatar = childAvatar;
          _childEquippedItems = childEquipped;
          _childSelectedCharacter = selectedCharacter;
          _totalPoints    = totalPoints;
          _totalGems      = totalGems;
          _badgesEarned   = badgesEarned;
          _lecturesWatched= lecturesWatched;
          _gamesPlayed    = gamesPlayed;
          _itemsBought    = itemsBought;
          _isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _parent = parentProfile;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[ParentDash] FATAL error loading child data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _navy))
          : CustomScrollView(
              slivers: [
                _buildSliverHero(context),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    ResponsiveHelper.isMobile(context) ? 16 : 24,
                    20,
                    ResponsiveHelper.isMobile(context) ? 16 : 24,
                    32,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildStatCards()
                          .animate()
                          .fadeIn(duration: 400.ms, delay: 200.ms)
                          .slideY(begin: 0.08, end: 0),
                      const SizedBox(height: 20),
                      _buildHighlights()
                          .animate()
                          .fadeIn(duration: 400.ms, delay: 300.ms)
                          .slideY(begin: 0.08, end: 0),
                      const SizedBox(height: 20),
                      _buildQuizSummary()
                          .animate()
                          .fadeIn(duration: 400.ms, delay: 350.ms)
                          .slideY(begin: 0.08, end: 0),
                      const SizedBox(height: 20),
                      _buildQuickActionsGrid(context)
                          .animate()
                          .fadeIn(duration: 400.ms, delay: 400.ms)
                          .slideY(begin: 0.08, end: 0),
                      if (_child != null) ...[
                        const SizedBox(height: 16),
                        _buildDangerButton(context)
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 500.ms),
                      ],
                    ]),
                  ),
                ),
              ],
            ),
    );
  }

  // ─── Sliver Hero ────────────────────────────────────────────────────────────

  Widget _buildSliverHero(BuildContext context) {
    final parentName = _parent?.name ?? 'Parent';
    final childName = _child?.name ?? 'your child';

    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      stretch: true,
      elevation: 0,
      backgroundColor: _navy,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
        onPressed: () => Navigator.maybePop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_navy, _blue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              // Decorative circle
              Positioned(
                right: -40,
                top: -40,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
              Positioned(
                left: -20,
                bottom: -30,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              // Content
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Hello, $parentName!',
                              style: GoogleFonts.nunito(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ).animate().fadeIn(duration: 400.ms, delay: 50.ms).slideX(begin: -0.1, end: 0),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Monitoring $childName\'s journey',
                                style: GoogleFonts.nunito(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ).animate().fadeIn(duration: 400.ms, delay: 100.ms),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Child avatar — ProfileAvatar already has its own border/glow
                      ProfileAvatar(
                        avatarIcon: _childAvatar?.avatarDetails?.avatarIcon ?? 'avatar_hero',
                        skinTone: _childAvatar?.skinTone ?? 1,
                        equippedItems: _childEquippedItems,
                        fluttermojiData: _childAvatar?.fluttermojiData,
                        characterImagePath: _childSelectedCharacter?.characterDetails?.assetPath,
                        size: 80,
                      ).animate().fadeIn(duration: 400.ms, delay: 150.ms).scale(begin: const Offset(0.85, 0.85)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        title: Text(
          'Parent Dashboard',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 56, bottom: 14),
      ),
    );
  }

  // ─── Stat Cards ─────────────────────────────────────────────────────────────

  Widget _buildStatCards() {
    return Row(
      children: [
        Expanded(
          child: _GradientStatCard(
            label: 'Total\nPoints',
            value: _totalPoints.toString(),
            icon: LucideIcons.star,
            gradientColors: const [Color(0xFF10B981), Color(0xFF34D399)],
            iconBgColor: const Color(0xFFD1FAE5),
            iconColor: const Color(0xFF065F46),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _GradientStatCard(
            label: 'Total\nGems',
            value: _totalGems.toString(),
            icon: LucideIcons.gem,
            gradientColors: const [Color(0xFFF59E0B), Color(0xFFFBBF24)],
            iconBgColor: const Color(0xFFFEF3C7),
            iconColor: const Color(0xFF92400E),
          ),
        ),
      ],
    );
  }

  // ─── Weekly Highlights ──────────────────────────────────────────────────────

  Widget _buildHighlights() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'This Week\'s Highlights',
                style: GoogleFonts.nunito(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _HighlightRow(
            icon: LucideIcons.bookOpen,
            label: 'Lectures watched',
            value: _lecturesWatched.toString(),
            iconBg: const Color(0xFFEFF6FF),
            iconColor: _navy,
          ),
          const _HighlightDivider(),
          _HighlightRow(
            icon: LucideIcons.award,
            label: 'Badges earned',
            value: _badgesEarned.toString(),
            iconBg: const Color(0xFFFFF7ED),
            iconColor: const Color(0xFFF97316),
          ),
          const _HighlightDivider(),
          _HighlightRow(
            icon: LucideIcons.gamepad2,
            label: 'Games played',
            value: _gamesPlayed.toString(),
            iconBg: const Color(0xFFF0FDF4),
            iconColor: const Color(0xFF16A34A),
          ),
          const _HighlightDivider(),
          _HighlightRow(
            icon: LucideIcons.shoppingBag,
            label: 'Items purchased',
            value: _itemsBought.toString(),
            iconBg: const Color(0xFFFDF4FF),
            iconColor: const Color(0xFF9333EA),
          ),
        ],
      ),
    );
  }

  // ─── Quiz Summary (hardcoded until quiz module is built) ─────────────────────

  Widget _buildQuizSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: const Color(0xFF9333EA),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Quiz Summary',
                style: GoogleFonts.nunito(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Sample data',
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF9333EA),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _HighlightRow(
            icon: LucideIcons.clipboardList,
            label: 'Quizzes taken',
            value: '3',
            iconBg: const Color(0xFFF3E8FF),
            iconColor: const Color(0xFF9333EA),
          ),
          const _HighlightDivider(),
          _HighlightRow(
            icon: LucideIcons.percent,
            label: 'Average quiz score',
            value: '78%',
            iconBg: const Color(0xFFEFF6FF),
            iconColor: const Color(0xFF3B82F6),
          ),
          const _HighlightDivider(),
          _HighlightRow(
            icon: LucideIcons.alertCircle,
            label: 'Total mistakes made',
            value: '12',
            iconBg: const Color(0xFFFFF1F2),
            iconColor: const Color(0xFFE11D48),
          ),
        ],
      ),
    );
  }

  // ─── Quick Actions Grid ──────────────────────────────────────────────────────

  Widget _buildQuickActionsGrid(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            'Quick Actions',
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E293B),
            ),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.25,
          children: [
            _ActionCard(
              label: 'Detailed\nReport',
              icon: LucideIcons.barChart2,
              gradientColors: const [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
              onTap: () {},
            ),
            _ActionCard(
              label: 'Translator',
              icon: LucideIcons.languages,
              gradientColors: const [Color(0xFF4F46E5), Color(0xFF818CF8)],
              onTap: () => Navigator.pushNamed(context, FeatureTranslatorScreen.routeName),
            ),
            _ActionCard(
              label: 'Learn\nSigns',
              icon: LucideIcons.hand,
              gradientColors: const [Color(0xFF0D9488), Color(0xFF2DD4BF)],
              onTap: () {},
            ),
            _ActionCard(
              label: 'SignBuddy\nAI',
              icon: LucideIcons.sparkles,
              gradientColors: const [Color(0xFFD97706), Color(0xFFFBBF24)],
              onTap: () => _openSignBuddy(context),
            ),
          ],
        ),
      ],
    );
  }

  void _openSignBuddy(BuildContext context) {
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
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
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
  }

  // ─── Danger Button ───────────────────────────────────────────────────────────

  Widget _buildDangerButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: Icon(LucideIcons.scanFace, size: 18, color: Colors.red.shade600),
        label: Text(
          'Reset Child\'s Face Data',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Colors.red.shade600,
          ),
        ),
        onPressed: () => _confirmResetFaceData(context),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          backgroundColor: Colors.white,
          side: BorderSide(color: Colors.red.shade300, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  Future<void> _confirmResetFaceData(BuildContext context) async {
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
            child: Text('Cancel', style: GoogleFonts.nunito(color: Colors.grey.shade600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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

// ─── Gradient Stat Card ───────────────────────────────────────────────────────

class _GradientStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final List<Color> gradientColors;
  final Color iconBgColor;
  final Color iconColor;

  const _GradientStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.gradientColors,
    required this.iconBgColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.nunito(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Highlight Row ────────────────────────────────────────────────────────────

class _HighlightRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconBg;
  final Color iconColor;

  const _HighlightRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconBg,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF334155),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF1E3A8A),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightDivider extends StatelessWidget {
  const _HighlightDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: const Color(0xFFF1F5F9),
    );
  }
}

// ─── Action Card ─────────────────────────────────────────────────────────────

class _ActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _ActionCard({
    required this.label,
    required this.icon,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: Colors.white),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                      height: 1.3,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
