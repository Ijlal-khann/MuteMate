import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/models/pending_reward_model.dart';

class RewardClaimCard extends StatelessWidget {
  final PendingRewardModel reward;
  final VoidCallback onClaim;
  final bool isLoading;

  const RewardClaimCard({
    super.key,
    required this.reward,
    required this.onClaim,
    this.isLoading = false,
  });

  IconData _getIconForRewardType(String rewardType) {
    switch (rewardType) {
      case 'quiz_completion':
        return Icons.quiz;
      case 'badge':
        return Icons.military_tech;
      case 'milestone':
        return Icons.flag;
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
      case 'quiz_completion':
        return Colors.blue;
      case 'badge':
        return Colors.amber;
      case 'milestone':
        return Colors.green;
      case 'lesson':
        return Colors.purple;
      case 'game':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getTypeLabel(String rewardType) {
    switch (rewardType) {
      case 'quiz_completion':
        return 'Quiz Completed';
      case 'badge':
        return 'Badge Unlocked';
      case 'milestone':
        return 'Milestone Reached';
      case 'lesson':
        return 'Lesson Completed';
      case 'game':
        return 'Game Won';
      default:
        return 'Reward';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColorForRewardType(reward.rewardType);
    final icon = _getIconForRewardType(reward.rewardType);

    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withOpacity(0.3), width: 2),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withOpacity(0.05),
              Colors.white,
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with icon and type
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getTypeLabel(reward.rewardType),
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: color,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reward.rewardName,
                          style: GoogleFonts.nunito(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              if (reward.rewardDescription != null) ...[
                const SizedBox(height: 12),
                Text(
                  reward.rewardDescription!,
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    color: Colors.grey[600],
                    height: 1.4,
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Rewards display
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Rewards:',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (reward.hasPoints) ...[
                      Icon(Icons.star, color: Colors.amber[700], size: 20),
                      const SizedBox(width: 4),
                      Text(
                        '${reward.pointsReward}',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber[800],
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (reward.hasGems) ...[
                      Icon(Icons.diamond, color: Colors.blue[700], size: 20),
                      const SizedBox(width: 4),
                      Text(
                        '${reward.gemsReward}',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[800],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Claim button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: isLoading ? null : onClaim,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.card_giftcard, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Claim Reward',
                              style: GoogleFonts.nunito(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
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


