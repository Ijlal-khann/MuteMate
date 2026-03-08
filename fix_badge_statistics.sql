-- ============================================
-- FIX: Badge Statistics After Manual Deletion
-- ============================================
-- Run this to sync badge counts after deleting user_badges records
-- This will fix ambiguous statistics data

-- ============================================
-- 1. RECALCULATE total_badges for all users
-- ============================================
UPDATE user_rewards ur
SET 
  total_badges = (
    SELECT COUNT(*)
    FROM user_badges ub
    WHERE ub.user_id = ur.user_id
  ),
  updated_at = NOW();

-- Verify the update
SELECT 
  ur.user_id,
  ur.total_badges as stored_count,
  (SELECT COUNT(*) FROM user_badges ub WHERE ub.user_id = ur.user_id) as actual_count,
  CASE 
    WHEN ur.total_badges = (SELECT COUNT(*) FROM user_badges ub WHERE ub.user_id = ur.user_id)
    THEN '✅ Synced'
    ELSE '❌ Mismatch'
  END as status
FROM user_rewards ur;

-- ============================================
-- 2. CLEAN UP orphaned pending_rewards for deleted badges
-- ============================================
-- Delete pending rewards for badges that no longer exist in user_badges
DELETE FROM pending_rewards
WHERE reward_type = 'badge'
  AND reward_source_id IS NOT NULL
  AND is_claimed = false
  AND NOT EXISTS (
    SELECT 1 
    FROM user_badges ub 
    WHERE ub.user_id = pending_rewards.user_id 
      AND ub.badge_id = pending_rewards.reward_source_id
  )
  AND NOT EXISTS (
    SELECT 1
    FROM badges b
    WHERE b.id = pending_rewards.reward_source_id
  );

-- Show how many were cleaned up
SELECT 
  'Cleaned up orphaned pending badge rewards' as action,
  COUNT(*) as records_deleted
FROM pending_rewards
WHERE reward_type = 'badge'
  AND reward_source_id IS NOT NULL
  AND is_claimed = false
  AND NOT EXISTS (
    SELECT 1
    FROM badges b
    WHERE b.id = reward_source_id
  );

-- ============================================
-- 3. RECALCULATE milestone progress (in case badges affected it)
-- ============================================
-- Update milestones that depend on badge count
UPDATE user_milestones um
SET 
  progress = ur.total_badges,
  is_completed = (ur.total_badges >= m.condition_value),
  completed_at = CASE 
    WHEN ur.total_badges >= m.condition_value THEN COALESCE(um.completed_at, NOW())
    ELSE NULL
  END,
  updated_at = NOW()
FROM user_rewards ur, milestones m
WHERE um.user_id = ur.user_id
  AND um.milestone_id = m.id
  AND m.condition_type IN ('total_badges', 'badge_count');

-- ============================================
-- 4. VERIFICATION - Show current state
-- ============================================
-- Show users and their badge counts
SELECT 
  u.email,
  ur.total_badges as badge_count_in_rewards,
  (SELECT COUNT(*) FROM user_badges ub WHERE ub.user_id = u.id) as actual_badges,
  (SELECT COUNT(*) FROM pending_rewards pr 
   WHERE pr.user_id = u.id 
     AND pr.reward_type = 'badge' 
     AND pr.is_claimed = false) as pending_badges
FROM users u
LEFT JOIN user_rewards ur ON ur.user_id = u.id
WHERE u.role = 'child'
ORDER BY u.created_at DESC;

-- ============================================
-- 5. OPTIONAL: Complete reset of a specific user's badges
-- ============================================
-- Uncomment and replace YOUR_USER_ID to completely reset a user's badge data

/*
-- Reset specific user (replace YOUR_USER_ID)
DO $$ 
DECLARE
  target_user_id UUID := 'YOUR_USER_ID'; -- Replace with actual user ID
BEGIN
  -- Delete all user badges
  DELETE FROM user_badges WHERE user_id = target_user_id;
  
  -- Delete pending badge rewards
  DELETE FROM pending_rewards 
  WHERE user_id = target_user_id 
    AND reward_type = 'badge';
  
  -- Reset badge count
  UPDATE user_rewards 
  SET total_badges = 0, updated_at = NOW()
  WHERE user_id = target_user_id;
  
  -- Reset badge-dependent milestones
  UPDATE user_milestones um
  SET progress = 0, is_completed = false, completed_at = NULL, updated_at = NOW()
  FROM milestones m
  WHERE um.user_id = target_user_id
    AND um.milestone_id = m.id
    AND m.condition_type IN ('total_badges', 'badge_count');
  
  RAISE NOTICE 'User badges reset successfully';
END $$;
*/

-- ============================================
-- 6. RESET ALL USERS (NUCLEAR OPTION - BE CAREFUL!)
-- ============================================
-- Uncomment to reset ALL users' badge data
-- USE WITH CAUTION!

/*
-- Delete all user badges
DELETE FROM user_badges;

-- Delete all pending badge rewards
DELETE FROM pending_rewards WHERE reward_type = 'badge';

-- Reset all badge counts
UPDATE user_rewards SET total_badges = 0, updated_at = NOW();

-- Reset badge-dependent milestones
UPDATE user_milestones um
SET progress = 0, is_completed = false, completed_at = NULL, updated_at = NOW()
FROM milestones m
WHERE um.milestone_id = m.id
  AND m.condition_type IN ('total_badges', 'badge_count');
*/






