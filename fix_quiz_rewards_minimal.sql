-- ============================================
-- MINIMAL FIX: Quiz Rewards System INSERT Policies
-- ============================================
-- This only fixes the ESSENTIAL tables needed for quiz rewards
-- Run this in Supabase SQL Editor

-- ============================================
-- 1. USER_REWARDS - Allow users to create their reward records
-- ============================================
DROP POLICY IF EXISTS "Users can insert own rewards" ON user_rewards;
CREATE POLICY "Users can insert own rewards"
  ON user_rewards FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 2. REWARD_TRANSACTIONS - Allow logging points/gems earned
-- ============================================
DROP POLICY IF EXISTS "Users can insert own transactions" ON reward_transactions;
CREATE POLICY "Users can insert own transactions"
  ON reward_transactions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 3. USER_BADGES - Allow users to earn badges
-- ============================================
DROP POLICY IF EXISTS "Users can insert own badges" ON user_badges;
CREATE POLICY "Users can insert own badges"
  ON user_badges FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 4. USER_MILESTONES - Allow milestone tracking
-- ============================================
DROP POLICY IF EXISTS "Users can insert own milestones" ON user_milestones;
CREATE POLICY "Users can insert own milestones"
  ON user_milestones FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own milestone progress" ON user_milestones;
CREATE POLICY "Users can update own milestone progress"
  ON user_milestones FOR UPDATE
  USING (auth.uid() = user_id);

-- ============================================
-- 5. PENDING_REWARDS - Allow creating pending rewards (if table exists)
-- ============================================
-- Check if pending_rewards table exists first
DO $$ 
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.tables 
    WHERE table_name = 'pending_rewards' AND table_schema = 'public'
  ) THEN
    -- Drop existing policies if they exist
    DROP POLICY IF EXISTS "Users can insert own pending rewards" ON pending_rewards;
    DROP POLICY IF EXISTS "Service can create pending rewards" ON pending_rewards;
    
    -- Create new policy
    CREATE POLICY "Users can insert own pending rewards"
      ON pending_rewards FOR INSERT
      WITH CHECK (auth.uid() = user_id);
  ELSE
    RAISE NOTICE 'pending_rewards table does not exist - skipping';
  END IF;
END $$;

-- ============================================
-- VERIFICATION - Check if policies were created
-- ============================================
SELECT 
  tablename,
  policyname,
  cmd as command
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('user_rewards', 'reward_transactions', 'user_badges', 'user_milestones', 'pending_rewards')
  AND cmd = 'INSERT'
ORDER BY tablename;

-- ============================================
-- Expected output:
-- You should see INSERT policies for:
-- - user_rewards
-- - reward_transactions  
-- - user_badges
-- - user_milestones
-- - pending_rewards (if table exists)
-- ============================================







