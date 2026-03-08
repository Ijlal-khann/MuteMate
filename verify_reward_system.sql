-- ============================================
-- VERIFY REWARD SYSTEM SETUP
-- ============================================
-- Run this SQL to check if your reward system is properly configured
-- This will help identify any missing components

-- ============================================
-- 1. CHECK IF TABLES EXIST
-- ============================================
SELECT 
  'Tables Check' as check_type,
  CASE 
    WHEN COUNT(*) = 11 THEN '✅ All reward tables exist'
    ELSE '❌ Missing ' || (11 - COUNT(*))::text || ' tables'
  END as status,
  string_agg(tablename, ', ') as tables_found
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN (
    'user_rewards',
    'titles',
    'user_titles',
    'badges',
    'user_badges',
    'milestones',
    'user_milestones',
    'reward_transactions',
    'avatar_items',
    'user_avatar_items',
    'certificates'
  );

-- ============================================
-- 2. CHECK INSERT POLICIES (CRITICAL)
-- ============================================
SELECT 
  'INSERT Policies' as check_type,
  tablename,
  CASE 
    WHEN COUNT(*) > 0 THEN '✅ Has INSERT policy'
    ELSE '❌ MISSING INSERT POLICY'
  END as status,
  string_agg(policyname, ', ') as policies
FROM pg_policies
WHERE schemaname = 'public'
  AND cmd = 'INSERT'
  AND tablename IN (
    'user_rewards',
    'reward_transactions',
    'user_badges',
    'user_milestones',
    'pending_rewards'
  )
GROUP BY tablename
ORDER BY tablename;

-- ============================================
-- 3. CHECK PENDING_REWARDS TABLE
-- ============================================
SELECT 
  'Pending Rewards Table' as check_type,
  CASE 
    WHEN EXISTS (
      SELECT 1 FROM information_schema.tables 
      WHERE table_name = 'pending_rewards' AND table_schema = 'public'
    ) THEN '✅ Pending rewards table exists'
    ELSE '❌ MISSING pending_rewards table - Run pending_rewards_schema.sql'
  END as status;

-- ============================================
-- 4. CHECK SEED DATA (BADGES & MILESTONES)
-- ============================================
SELECT 
  'Badge Seed Data' as check_type,
  COUNT(*) as count,
  CASE 
    WHEN COUNT(*) >= 10 THEN '✅ Badges seeded (' || COUNT(*)::text || ' badges)'
    WHEN COUNT(*) > 0 THEN '⚠️ Only ' || COUNT(*)::text || ' badges (expected 10+)'
    ELSE '❌ NO BADGES - Run seed_badges_milestones.sql'
  END as status
FROM badges
WHERE is_active = true;

SELECT 
  'Milestone Seed Data' as check_type,
  COUNT(*) as count,
  CASE 
    WHEN COUNT(*) >= 6 THEN '✅ Milestones seeded (' || COUNT(*)::text || ' milestones)'
    WHEN COUNT(*) > 0 THEN '⚠️ Only ' || COUNT(*)::text || ' milestones (expected 6+)'
    ELSE '❌ NO MILESTONES - Run seed_badges_milestones.sql'
  END as status
FROM milestones
WHERE is_active = true;

-- ============================================
-- 5. CHECK QUIZ-SPECIFIC BADGES
-- ============================================
SELECT 
  'Quiz Badges' as check_type,
  COUNT(*) as count,
  CASE 
    WHEN COUNT(*) >= 3 THEN '✅ Quiz badges exist (' || COUNT(*)::text || ' badges)'
    ELSE '❌ Missing quiz badges - Run seed_badges_milestones.sql'
  END as status,
  string_agg(name, ', ') as badge_names
FROM badges
WHERE condition_type IN ('complete_quizzes', 'quiz_count', 'perfect_quiz')
  AND is_active = true;

-- ============================================
-- 6. CHECK DEFAULT TITLE EXISTS
-- ============================================
SELECT 
  'Default Title' as check_type,
  CASE 
    WHEN COUNT(*) > 0 THEN '✅ Default title exists: ' || name
    ELSE '❌ NO DEFAULT TITLE - Run rewards_schema.sql'
  END as status
FROM titles
WHERE points_required = 0
LIMIT 1;

-- ============================================
-- 7. CHECK RLS IS ENABLED
-- ============================================
SELECT 
  'RLS Status' as check_type,
  tablename,
  CASE 
    WHEN rowsecurity THEN '✅ RLS enabled'
    ELSE '❌ RLS disabled'
  END as status
FROM pg_tables
WHERE schemaname = 'public'
  AND tablename IN (
    'user_rewards',
    'reward_transactions',
    'user_badges',
    'user_milestones',
    'pending_rewards'
  )
ORDER BY tablename;

-- ============================================
-- 8. SUMMARY CHECK - EVERYTHING OK?
-- ============================================
WITH checks AS (
  SELECT 
    (SELECT COUNT(*) FROM information_schema.tables 
     WHERE table_schema = 'public' AND table_name = 'pending_rewards') as has_pending_rewards,
    (SELECT COUNT(*) FROM pg_policies 
     WHERE tablename = 'user_rewards' AND cmd = 'INSERT') as has_rewards_insert,
    (SELECT COUNT(*) FROM pg_policies 
     WHERE tablename = 'reward_transactions' AND cmd = 'INSERT') as has_transactions_insert,
    (SELECT COUNT(*) FROM badges WHERE is_active = true) as badge_count,
    (SELECT COUNT(*) FROM milestones WHERE is_active = true) as milestone_count,
    (SELECT COUNT(*) FROM titles WHERE points_required = 0) as has_default_title
)
SELECT
  '🔍 OVERALL STATUS' as check_type,
  CASE 
    WHEN has_pending_rewards > 0 
     AND has_rewards_insert > 0 
     AND has_transactions_insert > 0
     AND badge_count >= 10
     AND milestone_count >= 6
     AND has_default_title > 0
    THEN '✅ ✅ ✅ ALL CHECKS PASSED - Reward system should work!'
    ELSE '❌ ISSUES FOUND - See details above and run fix_reward_system_rls.sql'
  END as status,
  CASE 
    WHEN has_pending_rewards = 0 THEN '❌ Missing pending_rewards table; '
    ELSE ''
  END ||
  CASE 
    WHEN has_rewards_insert = 0 THEN '❌ Missing user_rewards INSERT policy; '
    ELSE ''
  END ||
  CASE 
    WHEN has_transactions_insert = 0 THEN '❌ Missing reward_transactions INSERT policy; '
    ELSE ''
  END ||
  CASE 
    WHEN badge_count < 10 THEN '❌ Missing badges (' || badge_count::text || '/10); '
    ELSE ''
  END ||
  CASE 
    WHEN milestone_count < 6 THEN '❌ Missing milestones (' || milestone_count::text || '/6); '
    ELSE ''
  END ||
  CASE 
    WHEN has_default_title = 0 THEN '❌ Missing default title; '
    ELSE ''
  END as issues_found
FROM checks;

-- ============================================
-- 9. LIST ALL CURRENT POLICIES (FOR DEBUGGING)
-- ============================================
SELECT 
  'Current Policies' as info,
  tablename,
  policyname,
  cmd as command,
  CASE 
    WHEN qual IS NOT NULL THEN 'Has USING clause'
    ELSE 'No USING'
  END as using_clause,
  CASE 
    WHEN with_check IS NOT NULL THEN 'Has WITH CHECK'
    ELSE 'No WITH CHECK'
  END as with_check_clause
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'user_rewards',
    'reward_transactions',
    'user_badges',
    'user_milestones',
    'pending_rewards'
  )
ORDER BY tablename, cmd, policyname;







