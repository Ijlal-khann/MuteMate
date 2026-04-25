import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/reward_model.dart';
import 'package:mutemate/models/title_model.dart';
import 'package:mutemate/models/badge_model.dart';
import 'package:mutemate/models/milestone_model.dart';
import 'package:mutemate/models/avatar_item_model.dart';
import 'package:mutemate/models/certificate_model.dart';
import 'package:mutemate/models/pending_reward_model.dart';

class RewardService {
  // ============ PENDING REWARDS MANAGEMENT ============

  /// Create a pending reward (not yet claimed)
  static Future<PendingRewardModel?> createPendingReward({
    required String userId,
    required String rewardType,
    String? rewardSourceId,
    required String rewardName,
    String? rewardDescription,
    required int pointsReward,
    int gemsReward = 0,
  }) async {
    try {
      final data = await SupabaseService.client
          .from('pending_rewards')
          .insert({
            'user_id': userId,
            'reward_type': rewardType,
            'reward_source_id': rewardSourceId,
            'reward_name': rewardName,
            'reward_description': rewardDescription,
            'points_reward': pointsReward,
            'gems_reward': gemsReward,
            'is_claimed': false,
          })
          .select()
          .single();

      return PendingRewardModel.fromJson(data);
    } catch (e) {
      print('Error creating pending reward: $e');
      return null;
    }
  }

  /// Get all pending (unclaimed) rewards for a user
  static Future<List<PendingRewardModel>> getPendingRewards(String userId) async {
    try {
      final data = await SupabaseService.client
          .from('pending_rewards')
          .select()
          .eq('user_id', userId)
          .eq('is_claimed', false)
          .order('created_at', ascending: false);

      return (data as List)
          .map((json) => PendingRewardModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting pending rewards: $e');
      return [];
    }
  }

  /// Get count of pending rewards for notification badge
  static Future<int> getPendingRewardsCount(String userId) async {
    try {
      final data = await SupabaseService.client
          .from('pending_rewards')
          .select('id')
          .eq('user_id', userId)
          .eq('is_claimed', false);

      return (data as List).length;
    } catch (e) {
      print('Error getting pending rewards count: $e');
      return 0;
    }
  }

  /// Get pending rewards grouped by type
  static Future<Map<String, List<PendingRewardModel>>> getPendingRewardsByType(String userId) async {
    try {
      final rewards = await getPendingRewards(userId);
      final grouped = <String, List<PendingRewardModel>>{};
      
      for (final reward in rewards) {
        grouped.putIfAbsent(reward.rewardType, () => []).add(reward);
      }
      
      return grouped;
    } catch (e) {
      print('Error grouping pending rewards: $e');
      return {};
    }
  }

  /// Claim reward instantly (for one-tap claim)
  static Future<bool> claimRewardInstantly({
    required String userId,
    required String rewardId,
    required Function(int points, int gems) onSuccess,
  }) async {
    try {
      final success = await claimReward(userId, rewardId);
      
      if (success) {
        // Get the reward details to return points/gems earned
        // Note: reward is already claimed, but we can get it from pending_rewards
        final rewardData = await SupabaseService.client
            .from('pending_rewards')
            .select()
            .eq('id', rewardId)
            .maybeSingle();
            
        if (rewardData != null) {
          final reward = PendingRewardModel.fromJson(rewardData);
          onSuccess(reward.pointsReward, reward.gemsReward);
        }
      }
      
      return success;
    } catch (e) {
      print('Error claiming reward instantly: $e');
      return false;
    }
  }

  /// Get navigation target for a reward type
  static String getRewardNavigationTarget(String rewardType) {
    switch (rewardType) {
      case 'badge':
        return '/badges';
      case 'milestone':
        return '/milestones';
      case 'quiz_completion':
        return '/quiz';
      case 'lesson':
        return '/lectures';
      case 'game':
        return '/games';
      default:
        return '/badges';
    }
  }

  /// Claim a single pending reward
  static Future<bool> claimReward(String userId, String rewardId) async {
    try {
      // Get the reward details
      final rewardData = await SupabaseService.client
          .from('pending_rewards')
          .select()
          .eq('id', rewardId)
          .eq('user_id', userId)
          .eq('is_claimed', false)
          .maybeSingle();

      if (rewardData == null) {
        print('Reward not found or already claimed');
        return false;
      }

      final reward = PendingRewardModel.fromJson(rewardData);

      // Award points
      if (reward.pointsReward > 0) {
        await awardPoints(
          userId: userId,
          points: reward.pointsReward,
          source: reward.rewardType,
          sourceId: reward.rewardSourceId,
          description: 'Claimed: ${reward.rewardName}',
        );
      }

      // Award gems
      if (reward.gemsReward > 0) {
        await awardGems(
          userId: userId,
          gems: reward.gemsReward,
          source: reward.rewardType,
          sourceId: reward.rewardSourceId,
          description: 'Claimed: ${reward.rewardName}',
        );
      }

      // Handle specific reward types
      if (reward.rewardType == 'badge' && reward.rewardSourceId != null) {
        final badgeId = reward.rewardSourceId!; // Safe to use ! since we checked null above
        
        // Check if user already has this badge
        final existingBadge = await SupabaseService.client
            .from('user_badges')
            .select()
            .eq('user_id', userId)
            .eq('badge_id', badgeId)
            .maybeSingle();

        if (existingBadge == null) {
          // Create user_badge entry
          await SupabaseService.client.from('user_badges').insert({
            'user_id': userId,
            'badge_id': badgeId,
            'earned_at': DateTime.now().toIso8601String(),
          });
          
          // Increment total_badges count in user_rewards
          final currentRewards = await getUserRewards(userId);
          if (currentRewards != null) {
            await SupabaseService.client
                .from('user_rewards')
                .update({
                  'total_badges': currentRewards.totalBadges + 1,
                  'updated_at': DateTime.now().toIso8601String(),
                })
                .eq('user_id', userId);
          }
          
          print('✅ Badge awarded to user: ${reward.rewardName}');
        }
      } else if (reward.rewardType == 'milestone' && reward.rewardSourceId != null) {
        final milestoneId = reward.rewardSourceId!; // Safe to use ! since we checked null above
        
        // Mark milestone as completed
        await SupabaseService.client
            .from('user_milestones')
            .update({
              'is_completed': true,
              'completed_at': DateTime.now().toIso8601String(),
            })
            .eq('user_id', userId)
            .eq('milestone_id', milestoneId);
        print('✅ Milestone completed: ${reward.rewardName}');
      }

      // Mark as claimed
      await SupabaseService.client
          .from('pending_rewards')
          .update({
            'is_claimed': true,
            'claimed_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', rewardId);

      return true;
    } catch (e) {
      print('Error claiming reward: $e');
      return false;
    }
  }

  /// Claim all pending rewards for a user
  static Future<Map<String, dynamic>> claimAllRewards(String userId) async {
    try {
      final pendingRewards = await getPendingRewards(userId);
      
      if (pendingRewards.isEmpty) {
        return {
          'success': true,
          'count': 0,
          'totalPoints': 0,
          'totalGems': 0,
        };
      }

      int totalPoints = 0;
      int totalGems = 0;
      int claimedCount = 0;

      for (final reward in pendingRewards) {
        final success = await claimReward(userId, reward.id);
        if (success) {
          totalPoints += reward.pointsReward;
          totalGems += reward.gemsReward;
          claimedCount++;
        }
      }

      return {
        'success': true,
        'count': claimedCount,
        'totalPoints': totalPoints,
        'totalGems': totalGems,
      };
    } catch (e) {
      print('Error claiming all rewards: $e');
      return {
        'success': false,
        'count': 0,
        'totalPoints': 0,
        'totalGems': 0,
        'error': e.toString(),
      };
    }
  }

  /// Check badge eligibility and create pending rewards (not auto-award)
  static Future<List<BadgeModel>> checkBadgeEligibilityAndCreatePending(String userId) async {
    try {
      final rewards = await getUserRewards(userId);
      if (rewards == null) return [];

      final allBadges = await getAllBadges();
      final userBadges = await getUserBadges(userId);
      final earnedBadgeIds = userBadges.map((b) => b.badgeId).toSet();

      final newlyEligible = <BadgeModel>[];

      for (final badge in allBadges) {
        if (earnedBadgeIds.contains(badge.id)) continue;

        // Check if there's already a pending reward for this badge
        final existingPending = await SupabaseService.client
            .from('pending_rewards')
            .select()
            .eq('user_id', userId)
            .eq('reward_type', 'badge')
            .eq('reward_source_id', badge.id)
            .eq('is_claimed', false)
            .maybeSingle();

        if (existingPending != null) continue; // Already has pending reward

        bool eligible = false;

        switch (badge.conditionType) {
          case 'complete_quizzes':
          case 'quiz_count':
            // Count quiz completions from reward_transactions
            if (badge.conditionValue != null) {
              final quizData = await SupabaseService.client
                  .from('reward_transactions')
                  .select('id')
                  .eq('user_id', userId)
                  .eq('source', 'quiz');
              final quizCount = (quizData as List).length;
              
              print('🔍 Badge Check: ${badge.name}');
              print('   Condition: ${badge.conditionType} >= ${badge.conditionValue}');
              print('   Quiz Count: $quizCount');
              print('   Badge ID: ${badge.id}');
              
              eligible = quizCount >= badge.conditionValue!;
              print('   Eligible: $eligible');
            }
            break;
          case 'perfect_quiz':
            // Check if user has any perfect quiz (100% accuracy)
            // For now, check if there's a transaction with 'perfect' in description
            final perfectData = await SupabaseService.client
                .from('reward_transactions')
                .select('id')
                .eq('user_id', userId)
                .eq('source', 'quiz')
                .ilike('description', '%100%');
            eligible = (perfectData as List).isNotEmpty;
            break;
          case 'complete_lessons':
            if (badge.conditionValue != null) {
              final lessonData = await SupabaseService.client
                  .from('reward_transactions')
                  .select('id')
                  .eq('user_id', userId)
                  .eq('source', 'lecture');
              eligible = (lessonData as List).length >= badge.conditionValue!;
            }
            break;
          case 'earn_points':
          case 'total_points':
            if (badge.conditionValue != null) {
              eligible = rewards.totalPoints >= badge.conditionValue!;
            }
            break;
          case 'earn_gems':
            if (badge.conditionValue != null) {
              eligible = rewards.totalGems >= badge.conditionValue!;
            }
            break;
          case 'total_badges':
          case 'badge_count':
            if (badge.conditionValue != null) {
              eligible = rewards.totalBadges >= badge.conditionValue!;
            }
            break;
        }

        if (eligible) {
          // Create pending reward instead of auto-awarding
          print('✅ Creating pending reward for badge: ${badge.name} (ID: ${badge.id})');
          
          await createPendingReward(
            userId: userId,
            rewardType: 'badge',
            rewardSourceId: badge.id,
            rewardName: badge.name,
            rewardDescription: badge.description,
            pointsReward: badge.rewardPoints,
            gemsReward: badge.rewardGems,
          );

          newlyEligible.add(badge);
        }
      }

      return newlyEligible;
    } catch (e) {
      print('Error checking badge eligibility: $e');
      return [];
    }
  }

  /// Check milestones and create pending rewards (not auto-award)
  static Future<List<MilestoneModel>> checkMilestonesAndCreatePending(String userId) async {
    try {
      final rewards = await getUserRewards(userId);
      if (rewards == null) return [];

      final allMilestones = await getAllMilestones();
      final userMilestones = await getUserMilestones(userId);
      final milestoneMap = {
        for (var m in userMilestones) m.milestoneId: m
      };

      final newlyEligible = <MilestoneModel>[];

      for (final milestone in allMilestones) {
        var userMilestone = milestoneMap[milestone.id];

        // Initialize if doesn't exist
        if (userMilestone == null) {
          final newData = await SupabaseService.client
              .from('user_milestones')
              .insert({
                'user_id': userId,
                'milestone_id': milestone.id,
                'progress': 0,
                'is_completed': false,
              })
              .select()
              .single();

          userMilestone = UserMilestoneModel.fromJson(newData);
        }

        if (userMilestone.isCompleted) continue;

        // Calculate progress based on condition type
        int currentProgress = 0;

        switch (milestone.conditionType) {
          case 'total_points':
            currentProgress = rewards.totalPoints;
            break;
          case 'total_gems':
            currentProgress = rewards.totalGems;
            break;
          case 'lessons_completed':
            final lessonTxns = await SupabaseService.client
                .from('reward_transactions')
                .select('id')
                .eq('user_id', userId)
                .eq('source', 'lecture');
            currentProgress = (lessonTxns as List).length;
            break;
          case 'quizzes_passed':
          case 'quiz_count':
          case 'complete_quizzes':
            final quizData = await SupabaseService.client
                .from('reward_transactions')
                .select('id')
                .eq('user_id', userId)
                .eq('source', 'quiz');
            currentProgress = (quizData as List).length;
            break;
          case 'total_badges':
          case 'badge_count':
            currentProgress = rewards.totalBadges;
            break;
        }

        // Update progress
        final isCompleted = currentProgress >= milestone.conditionValue;

        await SupabaseService.client
            .from('user_milestones')
            .update({
              'progress': currentProgress,
              'is_completed': isCompleted,
              'completed_at': isCompleted ? DateTime.now().toIso8601String() : null,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', userMilestone.id);

        if (isCompleted && !userMilestone.isCompleted) {
          // Check if there's already a pending reward for this milestone
          final existingPending = await SupabaseService.client
              .from('pending_rewards')
              .select()
              .eq('user_id', userId)
              .eq('reward_type', 'milestone')
              .eq('reward_source_id', milestone.id)
              .eq('is_claimed', false)
              .maybeSingle();

          if (existingPending == null) {
            // Create pending reward instead of auto-awarding
            await createPendingReward(
              userId: userId,
              rewardType: 'milestone',
              rewardSourceId: milestone.id,
              rewardName: milestone.name,
              rewardDescription: milestone.motivationalMessage ?? milestone.description,
              pointsReward: milestone.rewardPoints,
              gemsReward: milestone.rewardGems,
            );

            newlyEligible.add(milestone);
          }
        }
      }

      return newlyEligible;
    } catch (e) {
      print('Error checking milestones: $e');
      return [];
    }
  }

  // ============ REWARD MANAGEMENT ============

  /// Get or create user rewards
  /// Fetch user rewards. Pass [createIfMissing] = false when reading
  /// on behalf of another user (e.g. parent reading child's data)
  /// to avoid an INSERT that would be blocked by RLS.
  static Future<RewardModel?> getUserRewards(
    String userId, {
    bool createIfMissing = true,
  }) async {
    try {
      final data = await SupabaseService.client
          .from('user_rewards')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (data != null) {
        return RewardModel.fromJson(data);
      }

      if (!createIfMissing) return null;

      // Get default title (Sign Rookie with 0 points)
      String? defaultTitleId;
      try {
        final titleData = await SupabaseService.client
            .from('titles')
            .select('id')
            .eq('points_required', 0)
            .limit(1)
            .maybeSingle();
        if (titleData != null) {
          defaultTitleId = titleData['id'] as String?;
        }
      } catch (e) {
        print('Warning: Could not get default title: $e');
      }

      // Create if doesn't exist
      final newData = await SupabaseService.client
          .from('user_rewards')
          .insert({
            'user_id': userId,
            'total_points': 0,
            'total_gems': 0,
            'total_badges': 0,
            if (defaultTitleId != null) 'current_title_id': defaultTitleId,
          })
          .select()
          .single();

      return RewardModel.fromJson(newData);
    } catch (e) {
      print('Error getting user rewards: $e');
      return null;
    }
  }

  /// Award points to user
  static Future<bool> awardPoints({
    required String userId,
    required int points,
    required String source, // e.g., "quiz", "lesson", "virtual_instructor"
    String? sourceId,
    String? description,
  }) async {
    try {
      // Get current rewards
      final rewards = await getUserRewards(userId);
      if (rewards == null) return false;

      // Update rewards
      await SupabaseService.client
          .from('user_rewards')
          .update({
            'total_points': rewards.totalPoints + points,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId);

      // Log transaction
      await SupabaseService.client.from('reward_transactions').insert({
        'user_id': userId,
        'transaction_type': 'points_earned',
        'amount': points,
        'source': source,
        'source_id': sourceId,
        'description': description ?? 'Earned $points points from $source',
      });

      // NOTE: We now check for badges/milestones manually and create pending rewards
      // This happens when claiming rewards, not when awarding points

      return true;
    } catch (e) {
      print('Error awarding points: $e');
      return false;
    }
  }

  /// Award gems to user
  static Future<bool> awardGems({
    required String userId,
    required int gems,
    required String source, // e.g., "game"
    String? sourceId,
    String? description,
  }) async {
    try {
      // Get current rewards
      final rewards = await getUserRewards(userId);
      if (rewards == null) return false;

      // Update rewards
      await SupabaseService.client
          .from('user_rewards')
          .update({
            'total_gems': rewards.totalGems + gems,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId);

      // Log transaction
      await SupabaseService.client.from('reward_transactions').insert({
        'user_id': userId,
        'transaction_type': 'gems_earned',
        'amount': gems,
        'source': source,
        'source_id': sourceId,
        'description': description ?? 'Earned $gems gems from $source',
      });

      return true;
    } catch (e) {
      print('Error awarding gems: $e');
      return false;
    }
  }

  /// Spend points
  static Future<bool> spendPoints({
    required String userId,
    required int points,
    required String source, // e.g., "shop"
    String? sourceId,
    String? description,
  }) async {
    try {
      final rewards = await getUserRewards(userId);
      if (rewards == null || rewards.totalPoints < points) {
        return false; // Insufficient points
      }

      await SupabaseService.client
          .from('user_rewards')
          .update({
            'total_points': rewards.totalPoints - points,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId);

      await SupabaseService.client.from('reward_transactions').insert({
        'user_id': userId,
        'transaction_type': 'points_spent',
        'amount': points,
        'source': source,
        'source_id': sourceId,
        'description': description ?? 'Spent $points points on $source',
      });

      return true;
    } catch (e) {
      print('Error spending points: $e');
      return false;
    }
  }

  /// Spend gems
  static Future<bool> spendGems({
    required String userId,
    required int gems,
    required String source,
    String? sourceId,
    String? description,
  }) async {
    try {
      final rewards = await getUserRewards(userId);
      if (rewards == null || rewards.totalGems < gems) {
        return false; // Insufficient gems
      }

      await SupabaseService.client
          .from('user_rewards')
          .update({
            'total_gems': rewards.totalGems - gems,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId);

      await SupabaseService.client.from('reward_transactions').insert({
        'user_id': userId,
        'transaction_type': 'gems_spent',
        'amount': gems,
        'source': source,
        'source_id': sourceId,
        'description': description ?? 'Spent $gems gems on $source',
      });

      return true;
    } catch (e) {
      print('Error spending gems: $e');
      return false;
    }
  }

  // ============ TITLE MANAGEMENT ============

  /// Get all titles
  static Future<List<TitleModel>> getAllTitles() async {
    try {
      final data = await SupabaseService.client
          .from('titles')
          .select()
          .order('display_order', ascending: true);

      return (data as List)
          .map((json) => TitleModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting titles: $e');
      return [];
    }
  }

  /// Get user's current title
  static Future<TitleModel?> getCurrentTitle(String userId) async {
    try {
      final rewards = await getUserRewards(userId);
      if (rewards?.currentTitleId == null) return null;

      final data = await SupabaseService.client
          .from('titles')
          .select()
          .eq('id', rewards!.currentTitleId!)
          .maybeSingle();

      return data != null ? TitleModel.fromJson(data) : null;
    } catch (e) {
      print('Error getting current title: $e');
      return null;
    }
  }

  /// Get next title user can unlock
  static Future<TitleModel?> getNextTitle(String userId) async {
    try {
      final rewards = await getUserRewards(userId);
      if (rewards == null) return null;

      final data = await SupabaseService.client
          .from('titles')
          .select()
          .gt('points_required', rewards.totalPoints)
          .order('points_required', ascending: true)
          .limit(1)
          .maybeSingle();

      return data != null ? TitleModel.fromJson(data) : null;
    } catch (e) {
      print('Error getting next title: $e');
      return null;
    }
  }

  // ============ BADGE MANAGEMENT ============

  /// Get all badges
  static Future<List<BadgeModel>> getAllBadges() async {
    try {
      final data = await SupabaseService.client
          .from('badges')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: true);

      return (data as List)
          .map((json) => BadgeModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting badges: $e');
      return [];
    }
  }

  /// Get user's earned badges
  static Future<List<UserBadgeModel>> getUserBadges(String userId) async {
    try {
      final data = await SupabaseService.client
          .from('user_badges')
          .select()
          .eq('user_id', userId)
          .order('earned_at', ascending: false);

      return (data as List)
          .map((json) => UserBadgeModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting user badges: $e');
      return [];
    }
  }

  /// Check if user is eligible for any badges and award them
  static Future<List<BadgeModel>> checkBadgeEligibility(String userId) async {
    try {
      final rewards = await getUserRewards(userId);
      if (rewards == null) return [];

      final allBadges = await getAllBadges();
      final userBadges = await getUserBadges(userId);
      final earnedBadgeIds = userBadges.map((b) => b.badgeId).toSet();

      final newlyEarned = <BadgeModel>[];

      for (final badge in allBadges) {
        if (earnedBadgeIds.contains(badge.id)) continue;

        bool eligible = false;

        switch (badge.conditionType) {
          case 'complete_lessons':
            // TODO: Check lesson completion count when lessons are implemented
            eligible = false;
            break;
          case 'perfect_quiz':
            // TODO: Check for perfect quiz scores
            eligible = false;
            break;
          case 'earn_points':
            if (badge.conditionValue != null) {
              eligible = rewards.totalPoints >= badge.conditionValue!;
            }
            break;
          case 'earn_gems':
            if (badge.conditionValue != null) {
              eligible = rewards.totalGems >= badge.conditionValue!;
            }
            break;
          case 'total_badges':
            if (badge.conditionValue != null) {
              eligible = rewards.totalBadges >= badge.conditionValue!;
            }
            break;
        }

        if (eligible) {
          // Award badge
          await SupabaseService.client.from('user_badges').insert({
            'user_id': userId,
            'badge_id': badge.id,
          });

          // Award badge rewards
          if (badge.rewardPoints > 0) {
            await awardPoints(
              userId: userId,
              points: badge.rewardPoints,
              source: 'badge',
              sourceId: badge.id,
              description: 'Badge reward: ${badge.name}',
            );
          }

          if (badge.rewardGems > 0) {
            await awardGems(
              userId: userId,
              gems: badge.rewardGems,
              source: 'badge',
              sourceId: badge.id,
              description: 'Badge reward: ${badge.name}',
            );
          }

          // Update total badges count
          await SupabaseService.client
              .from('user_rewards')
              .update({
                'total_badges': rewards.totalBadges + 1,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('user_id', userId);

          newlyEarned.add(badge);
        }
      }

      return newlyEarned;
    } catch (e) {
      print('Error checking badge eligibility: $e');
      return [];
    }
  }

  // ============ MILESTONE MANAGEMENT ============

  /// Get all milestones
  static Future<List<MilestoneModel>> getAllMilestones() async {
    try {
      final data = await SupabaseService.client
          .from('milestones')
          .select()
          .eq('is_active', true)
          .order('display_order', ascending: true);

      return (data as List)
          .map((json) => MilestoneModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting milestones: $e');
      return [];
    }
  }

  /// Get user milestones with progress
  static Future<List<UserMilestoneModel>> getUserMilestones(String userId) async {
    try {
      final data = await SupabaseService.client
          .from('user_milestones')
          .select()
          .eq('user_id', userId);

      return (data as List)
          .map((json) => UserMilestoneModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting user milestones: $e');
      return [];
    }
  }

  /// Check and update milestones
  static Future<List<MilestoneModel>> checkMilestones(String userId) async {
    try {
      final rewards = await getUserRewards(userId);
      if (rewards == null) return [];

      final allMilestones = await getAllMilestones();
      final userMilestones = await getUserMilestones(userId);
      final milestoneMap = {
        for (var m in userMilestones) m.milestoneId: m
      };

      final newlyCompleted = <MilestoneModel>[];

      for (final milestone in allMilestones) {
        var userMilestone = milestoneMap[milestone.id];

        // Initialize if doesn't exist
        if (userMilestone == null) {
          final newData = await SupabaseService.client
              .from('user_milestones')
              .insert({
                'user_id': userId,
                'milestone_id': milestone.id,
                'progress': 0,
                'is_completed': false,
              })
              .select()
              .single();

          userMilestone = UserMilestoneModel.fromJson(newData);
        }

        if (userMilestone.isCompleted) continue;

        // Calculate progress based on condition type
        int currentProgress = 0;

        switch (milestone.conditionType) {
          case 'total_points':
            currentProgress = rewards.totalPoints;
            break;
          case 'total_gems':
            currentProgress = rewards.totalGems;
            break;
          case 'lessons_completed':
            // TODO: Get lesson completion count when lessons are implemented
            currentProgress = 0;
            break;
          case 'quizzes_passed':
            // TODO: Get quiz completion count
            currentProgress = 0;
            break;
          case 'total_badges':
            currentProgress = rewards.totalBadges;
            break;
        }

        // Update progress
        final isCompleted = currentProgress >= milestone.conditionValue;

        await SupabaseService.client
            .from('user_milestones')
            .update({
              'progress': currentProgress,
              'is_completed': isCompleted,
              'completed_at': isCompleted ? DateTime.now().toIso8601String() : null,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', userMilestone.id);

        if (isCompleted && !userMilestone.isCompleted) {
          // Award milestone rewards
          if (milestone.rewardPoints > 0) {
            await awardPoints(
              userId: userId,
              points: milestone.rewardPoints,
              source: 'milestone',
              sourceId: milestone.id,
              description: 'Milestone reward: ${milestone.name}',
            );
          }

          if (milestone.rewardGems > 0) {
            await awardGems(
              userId: userId,
              gems: milestone.rewardGems,
              source: 'milestone',
              sourceId: milestone.id,
              description: 'Milestone reward: ${milestone.name}',
            );
          }

          newlyCompleted.add(milestone);
        }
      }

      return newlyCompleted;
    } catch (e) {
      print('Error checking milestones: $e');
      return [];
    }
  }

  // ============ AVATAR ITEMS ============

  /// Get all avatar items
  static Future<List<AvatarItemModel>> getAllAvatarItems() async {
    try {
      final data = await SupabaseService.client
          .from('avatar_items')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: true);

      return (data as List)
          .map((json) => AvatarItemModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting avatar items: $e');
      return [];
    }
  }

  /// Get user's owned avatar items
  static Future<List<UserAvatarItemModel>> getUserAvatarItems(String userId) async {
    try {
      final data = await SupabaseService.client
          .from('user_avatar_items')
          .select()
          .eq('user_id', userId);

      return (data as List)
          .map((json) => UserAvatarItemModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting user avatar items: $e');
      return [];
    }
  }

  /// Purchase avatar item
  static Future<bool> purchaseAvatarItem({
    required String userId,
    required String itemId,
    bool useGems = false,
  }) async {
    try {
      // Get item details
      final itemData = await SupabaseService.client
          .from('avatar_items')
          .select()
          .eq('id', itemId)
          .maybeSingle();

      if (itemData == null) return false;

      final item = AvatarItemModel.fromJson(itemData);

      // Check if already owned
      final owned = await SupabaseService.client
          .from('user_avatar_items')
          .select()
          .eq('user_id', userId)
          .eq('avatar_item_id', itemId)
          .maybeSingle();

      if (owned != null) return false; // Already owned

      // Check currency and spend
      if (useGems) {
        if (item.priceGems > 0) {
          final success = await spendGems(
            userId: userId,
            gems: item.priceGems,
            source: 'shop',
            sourceId: itemId,
            description: 'Purchased ${item.name}',
          );
          if (!success) return false;
        }
      } else {
        if (item.pricePoints > 0) {
          final success = await spendPoints(
            userId: userId,
            points: item.pricePoints,
            source: 'shop',
            sourceId: itemId,
            description: 'Purchased ${item.name}',
          );
          if (!success) return false;
        }
      }

      // Add to user's items
      await SupabaseService.client.from('user_avatar_items').insert({
        'user_id': userId,
        'avatar_item_id': itemId,
        'is_equipped': false,
      });

      return true;
    } catch (e) {
      print('Error purchasing avatar item: $e');
      return false;
    }
  }

  // ============ CERTIFICATES ============

  /// Get user certificates
  static Future<List<CertificateModel>> getUserCertificates(String userId) async {
    try {
      final data = await SupabaseService.client
          .from('certificates')
          .select()
          .eq('user_id', userId)
          .order('issued_at', ascending: false);

      return (data as List)
          .map((json) => CertificateModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting certificates: $e');
      return [];
    }
  }

  /// Generate certificate
  static Future<CertificateModel?> generateCertificate({
    required String userId,
    required String certificateType,
    required String certificateName,
    String? description,
    String? achievementId,
    Map<String, dynamic>? certificateData,
  }) async {
    try {
      final data = await SupabaseService.client
          .from('certificates')
          .insert({
            'user_id': userId,
            'certificate_type': certificateType,
            'certificate_name': certificateName,
            'description': description,
            'achievement_id': achievementId,
            'certificate_data': certificateData,
          })
          .select()
          .single();

      return CertificateModel.fromJson(data);
    } catch (e) {
      print('Error generating certificate: $e');
      return null;
    }
  }
}

