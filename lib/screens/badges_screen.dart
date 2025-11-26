import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/badge_model.dart';
import 'package:mutemate/models/pending_reward_model.dart';
import 'package:mutemate/widgets/claimable_badge_card.dart';
import 'package:mutemate/widgets/progress_dialog.dart';
import 'package:mutemate/widgets/claim_celebration.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class BadgesScreen extends StatefulWidget {
  static const String routeName = '/badges';
  const BadgesScreen({super.key});

  @override
  State<BadgesScreen> createState() => _BadgesScreenState();
}

class _BadgesScreenState extends State<BadgesScreen> {
  List<BadgeModel> _allBadges = [];
  List<UserBadgeModel> _userBadges = [];
  List<PendingRewardModel> _pendingBadges = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBadges();
  }

  Future<void> _loadBadges() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final allBadges = await RewardService.getAllBadges();
      final userBadges = await RewardService.getUserBadges(user.id);
      
      // Get pending badge rewards
      final allPending = await RewardService.getPendingRewards(user.id);
      final pendingBadges = allPending.where((r) => r.rewardType == 'badge').toList();

      if (mounted) {
        setState(() {
          _allBadges = allBadges;
          _userBadges = userBadges;
          _pendingBadges = pendingBadges;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading badges: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _isClaimed(String badgeId) {
    return _userBadges.any((b) => b.badgeId == badgeId);
  }

  bool _isClaimable(String badgeId) {
    return _pendingBadges.any((p) => p.rewardSourceId == badgeId);
  }

  BadgeState _getBadgeState(String badgeId) {
    if (_isClaimable(badgeId)) return BadgeState.claimable;
    if (_isClaimed(badgeId)) return BadgeState.claimed;
    return BadgeState.locked;
  }

  Future<void> _claimBadge(BadgeModel badge) async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;

      // Find the pending reward for this badge
      final pendingReward = _pendingBadges.firstWhere(
        (p) => p.rewardSourceId == badge.id,
      );

      // Claim the reward
      final success = await RewardService.claimReward(user.id, pendingReward.id);

      if (success && mounted) {
        // Show celebration
        ClaimCelebration.show(
          context,
          pointsEarned: pendingReward.pointsReward,
          gemsEarned: pendingReward.gemsReward,
          message: 'Badge Earned!',
        );

        // Wait for animation to complete
        await Future.delayed(const Duration(milliseconds: 2500));
        
        // Reload badges to update visual state
        await _loadBadges();
      }
    } catch (e) {
      print('Error claiming badge: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to claim badge'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _claimAllBadges() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null || _pendingBadges.isEmpty) return;

      // Show loading
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );
      }

      // Claim all badge rewards
      for (final pendingReward in _pendingBadges) {
        await RewardService.claimReward(user.id, pendingReward.id);
      }

      // Calculate total rewards
      final totalPoints = _pendingBadges.fold<int>(0, (sum, r) => sum + r.pointsReward);
      final totalGems = _pendingBadges.fold<int>(0, (sum, r) => sum + r.gemsReward);

      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        // Show celebration
        ClaimCelebration.show(
          context,
          pointsEarned: totalPoints,
          gemsEarned: totalGems,
          message: '${_pendingBadges.length} Badges Claimed!',
        );

        // Reload badges
        await Future.delayed(const Duration(milliseconds: 500));
        await _loadBadges();
      }
    } catch (e) {
      print('Error claiming all badges: $e');
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to claim all badges'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showLockedBadgeProgress(BadgeModel badge) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    // Get current progress based on badge condition
    int currentProgress = 0;
    
    try {
      if (badge.conditionType == 'quiz_count') {
        // Count quiz completions
        final data = await SupabaseService.client
            .from('reward_transactions')
            .select('id')
            .eq('user_id', user.id)
            .eq('source', 'quiz');
        currentProgress = (data as List).length;
      } else if (badge.conditionType == 'total_points') {
        // Get total points
        final reward = await RewardService.getUserRewards(user.id);
        currentProgress = reward?.totalPoints ?? 0;
      }
    } catch (e) {
      print('Error getting badge progress: $e');
    }

    if (mounted) {
      ProgressDialog.show(
        context,
        title: badge.name,
        description: badge.description,
        currentProgress: currentProgress,
        targetProgress: badge.conditionValue ?? 0,
        icon: Icons.military_tech,
        color: Colors.blue,
        motivationalMessage: 'Keep completing quizzes to unlock this badge!',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final claimableCount = _pendingBadges.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text('Badges', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          if (claimableCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton.icon(
                onPressed: _claimAllBadges,
                icon: const Icon(Icons.card_giftcard, color: Colors.white),
                label: Text(
                  'Claim All ($claimableCount)',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.amber.withOpacity(0.3),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _allBadges.isEmpty
              ? Center(
                  child: Text(
                    'No badges available',
                    style: GoogleFonts.nunito(),
                  ),
                )
              : Column(
                  children: [
                    if (claimableCount > 0)
                      Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.amber.shade400, Colors.orange.shade400],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.amber.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: Colors.white, size: 32),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'You have $claimableCount badge${claimableCount > 1 ? 's' : ''} ready to claim!',
                                style: GoogleFonts.nunito(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: GridView.builder(
                        padding: ResponsiveHelper.responsivePadding(context),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: ResponsiveHelper.responsiveGridCount(
                            context,
                            mobile: 2,
                            tablet: 3,
                            desktop: 4,
                          ),
                          crossAxisSpacing: ResponsiveHelper.responsiveSpacing(
                            context,
                            mobile: 12,
                            tablet: 16,
                            desktop: 20,
                          ),
                          mainAxisSpacing: ResponsiveHelper.responsiveSpacing(
                            context,
                            mobile: 12,
                            tablet: 16,
                            desktop: 20,
                          ),
                          childAspectRatio: 0.7,
                        ),
                        itemCount: _allBadges.length,
                        itemBuilder: (context, index) {
                          final badge = _allBadges[index];
                          final state = _getBadgeState(badge.id);
                          return ClaimableBadgeCard(
                            badge: badge,
                            state: state,
                            onTap: () {
                              if (state == BadgeState.claimable) {
                                _claimBadge(badge);
                              } else if (state == BadgeState.locked) {
                                _showLockedBadgeProgress(badge);
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

}

