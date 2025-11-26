import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/models/pending_reward_model.dart';
import 'package:mutemate/screens/badges_screen.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/widgets/claim_celebration.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PendingRewardsList {
  static void show(
    BuildContext context, {
    required List<PendingRewardModel> rewards,
    required VoidCallback onRewardClaimed,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PendingRewardsBottomSheet(
        rewards: rewards,
        onRewardClaimed: onRewardClaimed,
      ),
    );
  }
}

class PendingRewardsBottomSheet extends StatelessWidget {
  final List<PendingRewardModel> rewards;
  final VoidCallback onRewardClaimed;

  const PendingRewardsBottomSheet({
    super.key,
    required this.rewards,
    required this.onRewardClaimed,
  });

  IconData _getIconForRewardType(String rewardType) {
    switch (rewardType) {
      case 'badge':
        return Icons.military_tech;
      case 'milestone':
        return Icons.flag;
      case 'quiz_completion':
        return Icons.quiz;
      case 'lesson':
        return Icons.menu_book;
      case 'game':
        return Icons.videogame_asset;
      default:
        return Icons.card_giftcard;
    }
  }

  Color _getColorForRewardType(String rewardType) {
    switch (rewardType) {
      case 'badge':
        return Colors.amber;
      case 'milestone':
        return Colors.green;
      case 'quiz_completion':
        return Colors.blue;
      case 'lesson':
        return Colors.purple;
      case 'game':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getNavigationRoute(String rewardType) {
    switch (rewardType) {
      case 'badge':
        return BadgesScreen.routeName;
      case 'milestone':
        return '/milestones'; // Will be created
      case 'quiz_completion':
      case 'lesson':
      case 'game':
      default:
        return BadgesScreen.routeName; // Default fallback
    }
  }

  void _navigateToReward(BuildContext context, PendingRewardModel reward) {
    // Navigate to specific screen for badge/milestone claiming
    Navigator.pop(context); // Close bottom sheet
    Navigator.pushNamed(context, _getNavigationRoute(reward.rewardType)).then((_) {
      onRewardClaimed();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Group rewards by type
    final groupedRewards = <String, List<PendingRewardModel>>{};
    for (final reward in rewards) {
      groupedRewards.putIfAbsent(reward.rewardType, () => []).add(reward);
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.card_giftcard,
                        color: Colors.amber,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Unclaimed Rewards',
                            style: GoogleFonts.nunito(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            '${rewards.length} reward${rewards.length > 1 ? 's' : ''} waiting for you!',
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Rewards list
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: rewards.length,
                  itemBuilder: (context, index) {
                    final reward = rewards[index];
                    return _buildRewardItem(context, reward, index);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRewardItem(BuildContext context, PendingRewardModel reward, int index) {
    final color = _getColorForRewardType(reward.rewardType);
    final icon = _getIconForRewardType(reward.rewardType);

    return InkWell(
      onTap: () => _navigateToReward(context, reward),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3), width: 2),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reward.rewardName,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  if (reward.rewardDescription != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      reward.rewardDescription!,
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (reward.hasPoints) ...[
                        Icon(Icons.star, color: Colors.amber[700], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '+${reward.pointsReward}',
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber[800],
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (reward.hasGems) ...[
                        Icon(Icons.diamond, color: Colors.blue[700], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '+${reward.gemsReward}',
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[800],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Arrow
            Icon(
              Icons.arrow_forward_ios,
              color: color,
              size: 20,
            ),
          ],
        ),
      ),
    )
        .animate()
        .slideX(
          begin: 0.2,
          end: 0,
          duration: 300.ms,
          delay: (index * 50).ms,
          curve: Curves.easeOut,
        )
        .fadeIn(
          duration: 300.ms,
          delay: (index * 50).ms,
        );
  }
}

