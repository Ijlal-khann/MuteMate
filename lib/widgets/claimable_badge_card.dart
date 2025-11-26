import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mutemate/models/badge_model.dart';

enum BadgeState {
  locked,    // Not yet earned
  claimable, // Earned but not claimed
  claimed,   // Already claimed
}

class ClaimableBadgeCard extends StatelessWidget {
  final BadgeModel badge;
  final BadgeState state;
  final VoidCallback? onTap;
  final int? currentProgress;

  const ClaimableBadgeCard({
    super.key,
    required this.badge,
    required this.state,
    this.onTap,
    this.currentProgress,
  });

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case BadgeState.claimable:
        return _buildClaimableBadge(context);
      case BadgeState.claimed:
        return _buildClaimedBadge(context);
      case BadgeState.locked:
        return _buildLockedBadge(context);
    }
  }

  // Claimable badge with simple edge glow
  Widget _buildClaimableBadge(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.amber, width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.amber.withOpacity(0.6),
              blurRadius: 15,
              spreadRadius: 3,
            ),
          ],
        ),
        child: _buildBadgeContent(
          context,
          iconColor: Colors.blue,  // Full color
          showNew: true,
        ),
      ),
    );
  }

  // Claimed badge - full color, no special effects
  Widget _buildClaimedBadge(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300, width: 2),
      ),
      child: _buildBadgeContent(
        context,
        iconColor: Colors.blue,  // Full color for claimed
      ),
    );
  }

  // Locked badge - grayscale with lock icon
  Widget _buildLockedBadge(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade300, width: 2),
        ),
        child: _buildBadgeContent(
          context,
          iconColor: Colors.grey.shade400,
          showLock: true,
          opacity: 0.6,
        ),
      ),
    );
  }

  Widget _buildBadgeContent(
    BuildContext context, {
    required Color iconColor,
    bool showLock = false,
    bool showNew = false,
    double opacity = 1.0,
  }) {
    return Opacity(
      opacity: opacity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon with optional badges
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Main icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.military_tech,
                  size: 40,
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
          const SizedBox(height: 12),

          // Badge name
          Text(
            badge.name,
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: showLock ? Colors.grey.shade600 : Colors.black87,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),

          // Description
          Text(
            badge.description,
            style: GoogleFonts.nunito(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),

          // Rewards
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (badge.rewardPoints > 0) ...[
                Icon(Icons.star, color: Colors.amber.shade700, size: 16),
                const SizedBox(width: 4),
                Text(
                  '+${badge.rewardPoints}',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade800,
                  ),
                ),
              ],
              if (badge.rewardGems > 0) ...[
                const SizedBox(width: 8),
                Icon(Icons.diamond, color: Colors.blue.shade700, size: 16),
                const SizedBox(width: 4),
                Text(
                  '+${badge.rewardGems}',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade800,
                  ),
                ),
              ],
            ],
          ),

          // Progress indicator for locked badges
          if (showLock && currentProgress != null && badge.conditionValue != null) ...[
            const SizedBox(height: 8),
            Text(
              '$currentProgress / ${badge.conditionValue}',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          // Tap to claim hint
          if (showNew) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Tap to claim!',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber.shade900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

