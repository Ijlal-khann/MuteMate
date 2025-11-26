import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/models/milestone_model.dart';

enum MilestoneState {
  locked,    // Not yet earned
  claimable, // Earned but not claimed
  claimed,   // Already claimed
}

class MilestoneCard extends StatelessWidget {
  final MilestoneModel milestone;
  final MilestoneState state;
  final VoidCallback? onTap;
  final int? currentProgress;

  const MilestoneCard({
    super.key,
    required this.milestone,
    required this.state,
    this.onTap,
    this.currentProgress,
  });

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case MilestoneState.claimable:
        return _buildClaimableMilestone(context);
      case MilestoneState.claimed:
        return _buildClaimedMilestone(context);
      case MilestoneState.locked:
        return _buildLockedMilestone(context);
    }
  }

  // Claimable milestone with golden edge glow
  Widget _buildClaimableMilestone(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.amber,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.amber.withOpacity(0.6),
              blurRadius: 15,
              spreadRadius: 3,
            ),
          ],
        ),
        child: _buildMilestoneContent(
          context,
          iconColor: Colors.green.shade700,
          showNew: true,
        ),
      ),
    );
  }

  // Claimed milestone - full color, normal appearance
  Widget _buildClaimedMilestone(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300, width: 2),
      ),
      child: _buildMilestoneContent(
        context,
        iconColor: Colors.green,
      ),
    );
  }

  // Locked milestone - grayscale with progress bar
  Widget _buildLockedMilestone(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: 0.6,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade300, width: 2),
          ),
          child: _buildMilestoneContent(
            context,
            iconColor: Colors.grey.shade400,
            showLock: true,
            showProgress: true,
          ),
        ),
      ),
    );
  }

  Widget _buildMilestoneContent(
    BuildContext context, {
    required Color iconColor,
    bool showLock = false,
    bool showNew = false,
    bool showProgress = false,
  }) {
    final progress = showProgress && currentProgress != null && (milestone.conditionValue ?? 0) > 0
        ? ((currentProgress ?? 0) / (milestone.conditionValue ?? 1)).clamp(0.0, 1.0)
        : 0.0;

    return Row(
      children: [
        // Icon with optional badges
        Stack(
            clipBehavior: Clip.none,
            children: [
              // Main icon
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.flag,
                  size: 35,
                  color: iconColor,
                ),
              ),

              // Lock icon (locked)
              if (showLock)
                Positioned(
                  right: -5,
                  top: -5,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade600,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),

              // NEW badge (claimable)
              if (showNew)
                Positioned(
                  right: -10,
                  top: -10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Text(
                      'NEW',
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
        ),
        const SizedBox(width: 16),

        // Content
        Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Milestone name
                Text(
                  milestone.name,
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: showLock ? Colors.grey.shade600 : Colors.black87,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),

                // Description
                Text(
                  milestone.description ?? '',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),

                // Rewards
                Row(
                  children: [
                    if (milestone.rewardPoints > 0) ...[
                      Icon(Icons.star, color: Colors.amber.shade700, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '+${milestone.rewardPoints}',
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ],
                    if (milestone.rewardGems > 0) ...[
                      const SizedBox(width: 12),
                      Icon(Icons.diamond, color: Colors.blue.shade700, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '+${milestone.rewardGems}',
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800,
                        ),
                      ),
                    ],
                  ],
                ),

                // Progress bar for locked milestones
                if (showProgress && milestone.conditionValue != null) ...[
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progress',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${currentProgress ?? 0} / ${milestone.conditionValue ?? 0}',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: Colors.grey[300],
                          valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                        ),
                      ),
                    ],
                  ),
                ],

                // Tap to claim hint
                if (showNew) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '👆 Tap to claim!',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ),
                ],
              ],
            ),
        ),
      ],
    );
  }
}

