import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/pending_reward_model.dart';
import 'package:mutemate/widgets/reward_claim_card.dart';
import 'package:mutemate/widgets/confetti_widget.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class AchievementsScreen extends StatefulWidget {
  static const String routeName = '/achievements';
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  List<PendingRewardModel> _pendingRewards = [];
  bool _isLoading = true;
  bool _isClaimingAll = false;
  Set<String> _claimingRewards = {};
  bool _showConfetti = false;

  @override
  void initState() {
    super.initState();
    _loadPendingRewards();
  }

  Future<void> _loadPendingRewards() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final rewards = await RewardService.getPendingRewards(user.id);

      if (mounted) {
        setState(() {
          _pendingRewards = rewards;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading pending rewards: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _claimReward(PendingRewardModel reward) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    setState(() {
      _claimingRewards.add(reward.id);
    });

    try {
      final success = await RewardService.claimReward(user.id, reward.id);

      if (success) {
        // Show confetti
        setState(() => _showConfetti = true);

        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '🎉 Claimed ${reward.rewardSummary}!',
                style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }

        // Remove from list
        setState(() {
          _pendingRewards.removeWhere((r) => r.id == reward.id);
          _claimingRewards.remove(reward.id);
          _showConfetti = false;
        });

        // If no more rewards, pop back
        if (_pendingRewards.isEmpty && mounted) {
          await Future.delayed(const Duration(seconds: 1));
          if (mounted) {
            Navigator.of(context).pop(true); // Return true to indicate rewards were claimed
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _claimingRewards.remove(reward.id);
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to claim reward. Please try again.',
                style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('Error claiming reward: $e');
      if (mounted) {
        setState(() {
          _claimingRewards.remove(reward.id);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'An error occurred. Please try again.',
              style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _claimAllRewards() async {
    final user = SupabaseService.currentUser;
    if (user == null || _pendingRewards.isEmpty) return;

    setState(() {
      _isClaimingAll = true;
    });

    try {
      final result = await RewardService.claimAllRewards(user.id);

      if (result['success'] == true) {
        final totalPoints = result['totalPoints'] as int;
        final totalGems = result['totalGems'] as int;
        final count = result['count'] as int;

        // Show confetti
        setState(() => _showConfetti = true);

        // Show success message
        if (mounted) {
          final parts = <String>[];
          if (totalPoints > 0) parts.add('$totalPoints points');
          if (totalGems > 0) parts.add('$totalGems gems');

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '🎊 Claimed $count reward${count > 1 ? 's' : ''}! Earned ${parts.join(' and ')}!',
                style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }

        // Clear the list
        setState(() {
          _pendingRewards.clear();
          _isClaimingAll = false;
          _showConfetti = false;
        });

        // Pop back after showing success
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          Navigator.of(context).pop(true); // Return true to indicate rewards were claimed
        }
      } else {
        if (mounted) {
          setState(() {
            _isClaimingAll = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to claim rewards. Please try again.',
                style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('Error claiming all rewards: $e');
      if (mounted) {
        setState(() {
          _isClaimingAll = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'An error occurred. Please try again.',
              style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text(
          'Claim Rewards',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black87,
      ),
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _pendingRewards.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 80,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No Rewards to Claim',
                            style: GoogleFonts.nunito(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Complete quizzes and lessons to earn rewards!',
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        // Header with count
                        Container(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_pendingRewards.length} Reward${_pendingRewards.length > 1 ? 's' : ''} Available',
                                  style: GoogleFonts.nunito(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              if (_pendingRewards.length > 1)
                                ElevatedButton(
                                  onPressed: _isClaimingAll ? null : _claimAllRewards,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _isClaimingAll
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(
                                                Colors.white),
                                          ),
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.redeem, size: 20),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Claim All',
                                              style: GoogleFonts.nunito(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                            ],
                          ),
                        ),

                        // Rewards list
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _loadPendingRewards,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _pendingRewards.length,
                              itemBuilder: (context, index) {
                                final reward = _pendingRewards[index];
                                return RewardClaimCard(
                                  reward: reward,
                                  onClaim: () => _claimReward(reward),
                                  isLoading: _claimingRewards.contains(reward.id),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),

          // Confetti overlay
          if (_showConfetti)
            Positioned.fill(
              child: ConfettiWidget(
                isActive: _showConfetti,
                onComplete: () {
                  if (mounted) {
                    setState(() => _showConfetti = false);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}


