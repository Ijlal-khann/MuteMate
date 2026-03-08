-- ============================================
-- FIX: Missing RLS INSERT Policies for Reward System
-- ============================================
-- Run this SQL in your Supabase SQL Editor to fix the reward system
-- This adds missing INSERT policies that allow the app to create reward records

-- ============================================
-- 1. USER_REWARDS INSERT POLICY
-- ============================================
-- Allow users to insert their own reward records (when they first earn points)
CREATE POLICY IF NOT EXISTS "Users can insert own rewards"
  ON user_rewards FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 2. USER_BADGES INSERT POLICY
-- ============================================
-- Allow users to insert their own badge records (when they earn badges)
CREATE POLICY IF NOT EXISTS "Users can insert own badges"
  ON user_badges FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 3. USER_MILESTONES INSERT POLICY
-- ============================================
-- Allow users to insert their own milestone records
CREATE POLICY IF NOT EXISTS "Users can insert own milestones"
  ON user_milestones FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Allow users to update their own milestone progress
CREATE POLICY IF NOT EXISTS "Users can update own milestone progress"
  ON user_milestones FOR UPDATE
  USING (auth.uid() = user_id);

-- ============================================
-- 4. REWARD_TRANSACTIONS INSERT POLICY
-- ============================================
-- Allow users to insert their own reward transaction records (audit log)
CREATE POLICY IF NOT EXISTS "Users can insert own transactions"
  ON reward_transactions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 5. USER_AVATAR_ITEMS INSERT POLICY
-- ============================================
-- Allow users to insert their own avatar item purchases
CREATE POLICY IF NOT EXISTS "Users can insert own avatar items"
  ON user_avatar_items FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 6. USER_TITLES INSERT POLICY
-- ============================================
-- Allow users to insert their own title records (when earning titles)
CREATE POLICY IF NOT EXISTS "Users can insert own titles"
  ON user_titles FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 7. CERTIFICATES INSERT POLICY
-- ============================================
-- Allow users to insert their own certificates
CREATE POLICY IF NOT EXISTS "Users can insert own certificates"
  ON certificates FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- VERIFICATION
-- ============================================
-- Check if all policies are in place
SELECT 
  tablename, 
  policyname, 
  cmd as command,
  qual as using_expression,
  with_check as with_check_expression
FROM pg_policies 
WHERE schemaname = 'public' 
  AND tablename IN (
    'user_rewards', 
    'user_badges', 
    'user_milestones', 
    'reward_transactions',
    'user_avatar_items',
    'user_titles',
    'certificates'
  )
ORDER BY tablename, policyname;

-- ============================================
-- NOTES
-- ============================================
-- After running this, the reward system should work properly
-- Users will be able to:
-- - Earn points from quizzes
-- - Create reward transaction records
-- - Earn badges and milestones
-- - Track their progress







