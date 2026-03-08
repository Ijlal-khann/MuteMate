-- ============================================
-- RESET ALL BADGE DATA
-- ============================================
-- This script resets ALL badge data for ALL users
-- USE WITH CAUTION - This is irreversible!
-- ============================================

-- ============================================
-- STEP 1: Delete all user badge records
-- ============================================
DELETE FROM user_badges;

-- Show result
SELECT '✅ Step 1 Complete: Deleted all user badge records' as status;

-- ============================================
-- STEP 2: Delete all pending badge rewards
-- ============================================
DELETE FROM pending_rewards WHERE reward_type = 'badge';

-- Show result
SELECT '✅ Step 2 Complete: Deleted all pending badge rewards' as status;

-- ============================================
-- STEP 3: Reset total_badges count to 0 for all users
-- ============================================
UPDATE user_rewards 
SET 
  total_badges = 0, 
  updated_at = NOW();

-- Show result
SELECT '✅ Step 3 Complete: Reset badge counts to 0 in user_rewards' as status;

-- ============================================
-- STEP 4: Reset badge-dependent milestone progress
-- ============================================
UPDATE user_milestones um
SET 
  progress = 0, 
  is_completed = false, 
  completed_at = NULL, 
  updated_at = NOW()
FROM milestones m
WHERE um.milestone_id = m.id
  AND m.condition_type IN ('total_badges', 'badge_count');

-- Show result
SELECT '✅ Step 4 Complete: Reset badge-dependent milestone progress' as status;

-- ============================================
-- VERIFICATION: Confirm all badge data is reset
-- ============================================

-- Check 1: Verify no user_badges records exist
SELECT 
  '🔍 Verification Check 1: user_badges' as check_name,
  COUNT(*) as remaining_records,
  CASE 
    WHEN COUNT(*) = 0 THEN '✅ All user badges deleted'
    ELSE '❌ Some badges still exist!'
  END as status
FROM user_badges;

-- Check 2: Verify no pending badge rewards exist
SELECT 
  '🔍 Verification Check 2: pending_rewards' as check_name,
  COUNT(*) as remaining_records,
  CASE 
    WHEN COUNT(*) = 0 THEN '✅ All pending badge rewards deleted'
    ELSE '❌ Some pending rewards still exist!'
  END as status
FROM pending_rewards
WHERE reward_type = 'badge';

-- Check 3: Verify all user badge counts are 0
SELECT 
  '🔍 Verification Check 3: user_rewards badge counts' as check_name,
  COUNT(*) as total_users,
  SUM(CASE WHEN total_badges = 0 THEN 1 ELSE 0 END) as users_with_zero_badges,
  SUM(CASE WHEN total_badges > 0 THEN 1 ELSE 0 END) as users_with_badges,
  CASE 
    WHEN SUM(CASE WHEN total_badges > 0 THEN 1 ELSE 0 END) = 0 THEN '✅ All badge counts are 0'
    ELSE '❌ Some users still have badge counts!'
  END as status
FROM user_rewards;

-- Check 4: Verify badge-dependent milestones are reset
SELECT 
  '🔍 Verification Check 4: badge-dependent milestones' as check_name,
  COUNT(*) as total_milestones,
  SUM(CASE WHEN um.progress = 0 THEN 1 ELSE 0 END) as milestones_at_zero,
  SUM(CASE WHEN um.is_completed = true THEN 1 ELSE 0 END) as completed_milestones,
  CASE 
    WHEN SUM(CASE WHEN um.is_completed = true THEN 1 ELSE 0 END) = 0 
     AND SUM(CASE WHEN um.progress = 0 THEN 1 ELSE 0 END) = COUNT(*)
    THEN '✅ All badge milestones reset'
    ELSE '❌ Some milestones not reset!'
  END as status
FROM user_milestones um
JOIN milestones m ON m.id = um.milestone_id
WHERE m.condition_type IN ('total_badges', 'badge_count');

-- ============================================
-- FINAL SUMMARY
-- ============================================
SELECT 
  '🎯 FINAL SUMMARY' as report,
  (SELECT COUNT(*) FROM user_badges) as "user_badges (should be 0)",
  (SELECT COUNT(*) FROM pending_rewards WHERE reward_type = 'badge') as "pending badge rewards (should be 0)",
  (SELECT MAX(total_badges) FROM user_rewards) as "max badge count (should be 0)",
  (SELECT COUNT(*) FROM user_rewards WHERE total_badges > 0) as "users with badges (should be 0)",
  CASE 
    WHEN (SELECT COUNT(*) FROM user_badges) = 0
     AND (SELECT COUNT(*) FROM pending_rewards WHERE reward_type = 'badge') = 0
     AND (SELECT MAX(total_badges) FROM user_rewards) = 0
    THEN '✅ ALL BADGE DATA SUCCESSFULLY RESET!'
    ELSE '❌ Some data still remains - review checks above'
  END as final_status;

-- ============================================
-- SHOW USER STATISTICS (should all be 0)
-- ============================================
SELECT 
  u.email,
  ur.total_badges as badge_count,
  ur.total_points as points,
  ur.total_gems as gems
FROM users u
LEFT JOIN user_rewards ur ON ur.user_id = u.id
WHERE u.role = 'child'
ORDER BY u.created_at DESC;





