-- ============================================
-- FIX: Add INSERT policies for rewards tables
-- ============================================
-- This fixes the RLS error when users first access their rewards
-- Run this in your Supabase SQL Editor

-- Drop existing policies first (in case they exist)
DROP POLICY IF EXISTS "Users can insert own rewards" ON user_rewards;
DROP POLICY IF EXISTS "Users can insert own badges" ON user_badges;
DROP POLICY IF EXISTS "Users can insert own titles" ON user_titles;
DROP POLICY IF EXISTS "Users can insert own milestones" ON user_milestones;
DROP POLICY IF EXISTS "Users can update own milestones" ON user_milestones;
DROP POLICY IF EXISTS "Users can insert own avatar items" ON user_avatar_items;
DROP POLICY IF EXISTS "Users can insert own certificates" ON certificates;
DROP POLICY IF EXISTS "Users can insert own transactions" ON reward_transactions;

-- 1. Allow users to INSERT their own rewards record
CREATE POLICY "Users can insert own rewards"
  ON user_rewards FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- 2. Allow users to INSERT their own badges when earned
CREATE POLICY "Users can insert own badges"
  ON user_badges FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- 3. Allow users to INSERT their own titles when earned
CREATE POLICY "Users can insert own titles"
  ON user_titles FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- 4. Allow users to INSERT their own milestones
CREATE POLICY "Users can insert own milestones"
  ON user_milestones FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- 5. Allow users to update their own milestones
CREATE POLICY "Users can update own milestones"
  ON user_milestones FOR UPDATE
  USING (auth.uid() = user_id);

-- 6. Allow users to INSERT their own avatar item purchases
CREATE POLICY "Users can insert own avatar items"
  ON user_avatar_items FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- 7. Allow users to INSERT their own certificates
CREATE POLICY "Users can insert own certificates"
  ON certificates FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- 8. Allow users to INSERT their own reward transactions
CREATE POLICY "Users can insert own transactions"
  ON reward_transactions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- Verify policies were created
-- ============================================
SELECT 
  schemaname,
  tablename,
  policyname,
  cmd
FROM pg_policies 
WHERE tablename IN (
  'user_rewards', 
  'user_badges', 
  'user_titles', 
  'user_milestones',
  'user_avatar_items',
  'certificates',
  'reward_transactions'
)
ORDER BY tablename, policyname;

