-- ============================================
-- PENDING REWARDS TABLE FOR MANUAL CLAIMING
-- ============================================
-- Run this SQL in your Supabase SQL Editor
-- This adds the pending rewards system to your existing rewards schema

-- ============================================
-- PENDING REWARDS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS pending_rewards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reward_type TEXT NOT NULL, -- 'quiz_completion', 'badge', 'milestone', 'lesson', 'game'
  reward_source_id UUID, -- Reference to quiz_id, badge_id, milestone_id, etc.
  reward_name TEXT NOT NULL, -- Display name (e.g., "Quiz Completion", "First Steps Badge")
  reward_description TEXT, -- Description of the reward
  points_reward INTEGER DEFAULT 0,
  gems_reward INTEGER DEFAULT 0,
  is_claimed BOOLEAN DEFAULT FALSE,
  claimed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- INDEXES FOR PERFORMANCE
-- ============================================
CREATE INDEX IF NOT EXISTS idx_pending_rewards_user_id ON pending_rewards(user_id);
CREATE INDEX IF NOT EXISTS idx_pending_rewards_claimed ON pending_rewards(user_id, is_claimed);
CREATE INDEX IF NOT EXISTS idx_pending_rewards_type ON pending_rewards(reward_type);

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================
ALTER TABLE pending_rewards ENABLE ROW LEVEL SECURITY;

-- Users can view their own pending rewards
CREATE POLICY "Users can view own pending rewards"
  ON pending_rewards FOR SELECT
  USING (auth.uid() = user_id);

-- Users can update their own pending rewards (for claiming)
CREATE POLICY "Users can update own pending rewards"
  ON pending_rewards FOR UPDATE
  USING (auth.uid() = user_id);

-- Service can insert pending rewards for users
CREATE POLICY "Service can create pending rewards"
  ON pending_rewards FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Admins can manage all pending rewards
CREATE POLICY "Admins can manage all pending rewards"
  ON pending_rewards FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'admin'
    )
  );

-- ============================================
-- FUNCTION: Get pending rewards count
-- ============================================
CREATE OR REPLACE FUNCTION get_pending_rewards_count(p_user_id UUID)
RETURNS INTEGER AS $$
BEGIN
  RETURN (
    SELECT COUNT(*)::INTEGER
    FROM pending_rewards
    WHERE user_id = p_user_id
      AND is_claimed = FALSE
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================
-- NOTES
-- ============================================
-- This table stores all rewards that are earned but not yet claimed
-- Users must manually claim rewards to add points/gems to their account
-- This creates an engaging RPG-style reward claiming experience


