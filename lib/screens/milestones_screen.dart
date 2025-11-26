import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/milestone_model.dart';
import 'package:mutemate/models/pending_reward_model.dart';
import 'package:mutemate/widgets/milestone_card.dart';
import 'package:mutemate/widgets/progress_dialog.dart';
import 'package:mutemate/widgets/claim_celebration.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class MilestonesScreen extends StatefulWidget {
  static const String routeName = '/milestones';
  const MilestonesScreen({super.key});

  @override
  State<MilestonesScreen> createState() => _MilestonesScreenState();
}

class _MilestonesScreenState extends State<MilestonesScreen> {
  List<MilestoneModel> _allMilestones = [];
  List<UserMilestoneModel> _userMilestones = [];
  List<PendingRewardModel> _pendingMilestones = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMilestones();
  }

  Future<void> _loadMilestones() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final allMilestones = await RewardService.getAllMilestones();
      final userMilestones = await RewardService.getUserMilestones(user.id);
      
      // Get pending milestone rewards
      final allPending = await RewardService.getPendingRewards(user.id);
      final pendingMilestones = allPending.where((r) => r.rewardType == 'milestone').toList();

      if (mounted) {
        setState(() {
          _allMilestones = allMilestones;
          _userMilestones = userMilestones;
          _pendingMilestones = pendingMilestones;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading milestones: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _isClaimed(String milestoneId) {
    return _userMilestones.any((m) => m.milestoneId == milestoneId);
  }

  bool _isClaimable(String milestoneId) {
    return _pendingMilestones.any((p) => p.rewardSourceId == milestoneId);
  }

  MilestoneState _getMilestoneState(String milestoneId) {
    if (_isClaimable(milestoneId)) return MilestoneState.claimable;
    if (_isClaimed(milestoneId)) return MilestoneState.claimed;
    return MilestoneState.locked;
  }

  Future<void> _claimMilestone(MilestoneModel milestone) async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;

      // Find the pending reward for this milestone
      final pendingReward = _pendingMilestones.firstWhere(
        (p) => p.rewardSourceId == milestone.id,
      );

      // Claim the reward
      final success = await RewardService.claimReward(user.id, pendingReward.id);

      if (success && mounted) {
        // Show celebration
        ClaimCelebration.show(
          context,
          pointsEarned: pendingReward.pointsReward,
          gemsEarned: pendingReward.gemsReward,
          message: 'Milestone Reached!',
        );

        // Reload milestones
        await Future.delayed(const Duration(milliseconds: 500));
        await _loadMilestones();
      }
    } catch (e) {
      print('Error claiming milestone: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to claim milestone'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _claimAllMilestones() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null || _pendingMilestones.isEmpty) return;

      // Show loading
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );
      }

      // Claim all milestone rewards
      for (final pendingReward in _pendingMilestones) {
        await RewardService.claimReward(user.id, pendingReward.id);
      }

      // Calculate total rewards
      final totalPoints = _pendingMilestones.fold<int>(0, (sum, r) => sum + r.pointsReward);
      final totalGems = _pendingMilestones.fold<int>(0, (sum, r) => sum + r.gemsReward);

      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        // Show celebration
        ClaimCelebration.show(
          context,
          pointsEarned: totalPoints,
          gemsEarned: totalGems,
          message: '${_pendingMilestones.length} Milestones Claimed!',
        );

        // Reload milestones
        await Future.delayed(const Duration(milliseconds: 500));
        await _loadMilestones();
      }
    } catch (e) {
      print('Error claiming all milestones: $e');
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to claim all milestones'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showLockedMilestoneProgress(MilestoneModel milestone) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    // Get current progress based on milestone condition
    int currentProgress = 0;
    
    try {
      if (milestone.conditionType == 'total_points') {
        // Get total points
        final reward = await RewardService.getUserRewards(user.id);
        currentProgress = reward?.totalPoints ?? 0;
      } else if (milestone.conditionType == 'quiz_count') {
        // Count quiz completions
        final data = await SupabaseService.client
            .from('reward_transactions')
            .select('id')
            .eq('user_id', user.id)
            .eq('source', 'quiz');
        currentProgress = (data as List).length;
      } else if (milestone.conditionType == 'badge_count') {
        // Count badges earned
        final badges = await RewardService.getUserBadges(user.id);
        currentProgress = badges.length;
      }
    } catch (e) {
      print('Error getting milestone progress: $e');
    }

    if (mounted) {
      ProgressDialog.show(
        context,
        title: milestone.name,
        description: milestone.description ?? 'Complete this milestone to earn rewards!',
        currentProgress: currentProgress,
        targetProgress: milestone.conditionValue,
        icon: Icons.flag,
        color: Colors.green,
        motivationalMessage: milestone.motivationalMessage ?? 'You\'re making great progress! Keep it up!',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final claimableCount = _pendingMilestones.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text('Milestones', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          if (claimableCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton.icon(
                onPressed: _claimAllMilestones,
                icon: const Icon(Icons.card_giftcard, color: Colors.white),
                label: Text(
                  'Claim All ($claimableCount)',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.green.withOpacity(0.3),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _allMilestones.isEmpty
              ? Center(
                  child: Text(
                    'No milestones available',
                    style: GoogleFonts.nunito(),
                  ),
                )
              : Column(
                  children: [
                    if (claimableCount > 0)
                      Container(
                        margin: ResponsiveHelper.responsivePadding(context),
                        padding: ResponsiveHelper.responsivePadding(context),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.green.shade400, Colors.teal.shade400],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.flag, color: Colors.white, size: 32),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'You have $claimableCount milestone${claimableCount > 1 ? 's' : ''} ready to claim!',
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
                      child: ListView.builder(
                        padding: ResponsiveHelper.responsivePadding(context),
                        itemCount: _allMilestones.length,
                        itemBuilder: (context, index) {
                          final milestone = _allMilestones[index];
                          final state = _getMilestoneState(milestone.id);
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: ResponsiveHelper.responsiveSpacing(context, mobile: 12, tablet: 16, desktop: 20),
                            ),
                            child: MilestoneCard(
                              milestone: milestone,
                              state: state,
                              onTap: () {
                                if (state == MilestoneState.claimable) {
                                  _claimMilestone(milestone);
                                } else if (state == MilestoneState.locked) {
                                  _showLockedMilestoneProgress(milestone);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

