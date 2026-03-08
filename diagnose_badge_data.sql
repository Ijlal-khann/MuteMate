-- ============================================
-- DIAGNOSE: Badge Statistics Issues
-- ============================================
-- Run this first to see what data inconsistencies exist

-- ============================================
-- 1. CHECK: Badge count mismatches
-- ============================================
SELECT 
  '🔍 BADGE COUNT MISMATCH CHECK' as check_name,
  u.email,
  u.id as user_id,
  ur.total_badges as "count_in_user_rewards",
  (SELECT COUNT(*) FROM user_badges ub WHERE ub.user_id = u.id) as "actual_badges_owned",
  ur.total_badges - (SELECT COUNT(*) FROM user_badges ub WHERE ub.user_id = u.id) as "difference",
  CASE 
    WHEN ur.total_badges = (SELECT COUNT(*) FROM user_badges ub WHERE ub.user_id = u.id)
    THEN '✅ Synced'
    ELSE '❌ OUT OF SYNC!'
  END as status
FROM users u
LEFT JOIN user_rewards ur ON ur.user_id = u.id
WHERE u.role = 'child'
ORDER BY ABS(ur.total_badges - (SELECT COUNT(*) FROM user_badges ub WHERE ub.user_id = u.id)) DESC;

-- ============================================
-- 2. CHECK: Orphaned pending badge rewards
-- ============================================
SELECT 
  '🔍 ORPHANED PENDING BADGE REWARDS' as check_name,
  pr.user_id,
  pr.reward_name,
  pr.reward_source_id as badge_id,
  CASE 
    WHEN EXISTS (SELECT 1 FROM badges b WHERE b.id = pr.reward_source_id)
    THEN '✅ Badge exists'
    ELSE '❌ Badge deleted!'
  END as badge_status,
  pr.created_at
FROM pending_rewards pr
WHERE pr.reward_type = 'badge'
  AND pr.is_claimed = false
ORDER BY pr.created_at DESC;

-- ============================================
-- 3. CHECK: Badge-dependent milestones
-- ============================================
SELECT 
  '🔍 MILESTONE PROGRESS (Badge-dependent)' as check_name,
  u.email,
  m.name as milestone_name,
  um.progress as "current_progress",
  ur.total_badges as "actual_badge_count",
  m.condition_value as "required_badges",
  CASE 
    WHEN um.progress = ur.total_badges THEN '✅ Synced'
    ELSE '❌ Progress mismatch!'
  END as status,
  um.is_completed
FROM user_milestones um
JOIN users u ON u.id = um.user_id
JOIN milestones m ON m.id = um.milestone_id
JOIN user_rewards ur ON ur.user_id = u.id
WHERE m.condition_type IN ('total_badges', 'badge_count')
ORDER BY u.email, m.display_order;

-- ============================================
-- 4. SUMMARY: What needs fixing?
-- ============================================
WITH issue_counts AS (
  SELECT
    (SELECT COUNT(*) 
     FROM users u 
     LEFT JOIN user_rewards ur ON ur.user_id = u.id
     WHERE u.role = 'child'
       AND ur.total_badges != (SELECT COUNT(*) FROM user_badges ub WHERE ub.user_id = u.id)
    ) as users_with_wrong_badge_count,
    
    (SELECT COUNT(*) 
     FROM pending_rewards pr
     WHERE pr.reward_type = 'badge'
       AND pr.is_claimed = false
       AND NOT EXISTS (SELECT 1 FROM badges b WHERE b.id = pr.reward_source_id)
    ) as orphaned_pending_rewards,
    
    (SELECT COUNT(*)
     FROM user_milestones um
     JOIN milestones m ON m.id = um.milestone_id
     JOIN user_rewards ur ON ur.user_id = um.user_id
     WHERE m.condition_type IN ('total_badges', 'badge_count')
       AND um.progress != ur.total_badges
    ) as milestones_with_wrong_progress
)
SELECT
  '📊 SUMMARY OF ISSUES' as report,
  users_with_wrong_badge_count as "❌ Users with wrong badge count",
  orphaned_pending_rewards as "❌ Orphaned pending rewards",
  milestones_with_wrong_progress as "❌ Milestones with wrong progress",
  CASE 
    WHEN users_with_wrong_badge_count = 0 
     AND orphaned_pending_rewards = 0 
     AND milestones_with_wrong_progress = 0
    THEN '✅ No issues found - all data is synced!'
    ELSE '❌ Issues found - run fix_badge_statistics.sql to fix'
  END as recommendation
FROM issue_counts;

-- ============================================
-- 5. SHOW: What badges each user actually has
-- ============================================
SELECT 
  '👤 USER BADGE DETAILS' as section,
  u.email,
  b.name as badge_name,
  ub.earned_at,
  CASE 
    WHEN b.id IS NULL THEN '❌ Badge deleted from badges table!'
    ELSE '✅ Valid'
  END as badge_validity
FROM user_badges ub
JOIN users u ON u.id = ub.user_id
LEFT JOIN badges b ON b.id = ub.badge_id
ORDER BY u.email, ub.earned_at DESC;






