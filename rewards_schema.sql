-- ============================================
-- REWARDS SYSTEM SCHEMA FOR SUPABASE
-- ============================================
-- Run this SQL in your Supabase SQL Editor
-- This extends the existing database_schema.sql

-- ============================================
-- 1. TITLES TABLE (Performance Titles) - MUST BE FIRST (referenced by user_rewards)
-- ============================================
CREATE TABLE IF NOT EXISTS titles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE, -- e.g., "Sign Rookie", "Sign Master", "Crown Gild", "Bronze"
  points_required INTEGER NOT NULL DEFAULT 0,
  icon_name TEXT, -- Icon identifier
  color TEXT, -- Color code (e.g., "#FFD700" for gold)
  description TEXT,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- 2. USER REWARDS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS user_rewards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  total_points INTEGER DEFAULT 0,
  total_gems INTEGER DEFAULT 0,
  current_title_id UUID REFERENCES titles(id),
  total_badges INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id)
);

-- ============================================
-- 3. USER TITLES TABLE (Title History)
-- ============================================
CREATE TABLE IF NOT EXISTS user_titles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title_id UUID NOT NULL REFERENCES titles(id) ON DELETE CASCADE,
  earned_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, title_id)
);

-- ============================================
-- 4. BADGES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS badges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  description TEXT NOT NULL,
  icon_name TEXT, -- Icon identifier
  condition_type TEXT NOT NULL, -- e.g., "complete_lessons", "perfect_quiz", "earn_points"
  condition_value INTEGER, -- e.g., 10 for "complete 10 lessons"
  reward_points INTEGER DEFAULT 0,
  reward_gems INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- 5. USER BADGES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS user_badges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  badge_id UUID NOT NULL REFERENCES badges(id) ON DELETE CASCADE,
  earned_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, badge_id)
);

-- ============================================
-- 6. MILESTONES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS milestones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  condition_type TEXT NOT NULL, -- e.g., "total_points", "lessons_completed", "quizzes_passed"
  condition_value INTEGER NOT NULL,
  reward_points INTEGER DEFAULT 0,
  reward_gems INTEGER DEFAULT 0,
  motivational_message TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- 7. USER MILESTONES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS user_milestones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  milestone_id UUID NOT NULL REFERENCES milestones(id) ON DELETE CASCADE,
  progress INTEGER DEFAULT 0, -- Current progress towards milestone
  is_completed BOOLEAN DEFAULT FALSE,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, milestone_id)
);

-- ============================================
-- 8. AVATAR ITEMS TABLE (Shop Items)
-- ============================================
CREATE TABLE IF NOT EXISTS avatar_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  item_type TEXT NOT NULL, -- e.g., "costume", "emote", "accessory"
  price_points INTEGER DEFAULT 0, -- Price in points
  price_gems INTEGER DEFAULT 0, -- Price in gems
  icon_name TEXT,
  unlock_condition_type TEXT, -- e.g., "title", "badge", "milestone"
  unlock_condition_value TEXT, -- e.g., title_id or badge_id
  is_premium BOOLEAN DEFAULT FALSE,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- 9. USER AVATAR ITEMS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS user_avatar_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  avatar_item_id UUID NOT NULL REFERENCES avatar_items(id) ON DELETE CASCADE,
  purchased_at TIMESTAMPTZ DEFAULT NOW(),
  is_equipped BOOLEAN DEFAULT FALSE,
  UNIQUE(user_id, avatar_item_id)
);

-- ============================================
-- 10. CERTIFICATES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS certificates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  certificate_type TEXT NOT NULL, -- e.g., "badge", "title", "milestone", "course_completion"
  certificate_name TEXT NOT NULL,
  description TEXT,
  achievement_id UUID, -- Reference to badge_id, title_id, or milestone_id
  issued_at TIMESTAMPTZ DEFAULT NOW(),
  certificate_data JSONB, -- Store certificate template data
  UNIQUE(user_id, certificate_type, achievement_id)
);

-- ============================================
-- 11. REWARD TRANSACTIONS TABLE (Audit Log)
-- ============================================
CREATE TABLE IF NOT EXISTS reward_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  transaction_type TEXT NOT NULL, -- e.g., "points_earned", "gems_earned", "points_spent", "gems_spent"
  amount INTEGER NOT NULL,
  source TEXT, -- e.g., "quiz", "lesson", "game", "shop"
  source_id UUID, -- Reference to quiz_id, lesson_id, game_id, etc.
  description TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- 12. INDEXES FOR PERFORMANCE
-- ============================================
CREATE INDEX IF NOT EXISTS idx_user_rewards_user_id ON user_rewards(user_id);
CREATE INDEX IF NOT EXISTS idx_user_titles_user_id ON user_titles(user_id);
CREATE INDEX IF NOT EXISTS idx_user_titles_title_id ON user_titles(title_id);
CREATE INDEX IF NOT EXISTS idx_user_badges_user_id ON user_badges(user_id);
CREATE INDEX IF NOT EXISTS idx_user_badges_badge_id ON user_badges(badge_id);
CREATE INDEX IF NOT EXISTS idx_user_milestones_user_id ON user_milestones(user_id);
CREATE INDEX IF NOT EXISTS idx_user_milestones_milestone_id ON user_milestones(milestone_id);
CREATE INDEX IF NOT EXISTS idx_user_avatar_items_user_id ON user_avatar_items(user_id);
CREATE INDEX IF NOT EXISTS idx_certificates_user_id ON certificates(user_id);
CREATE INDEX IF NOT EXISTS idx_reward_transactions_user_id ON reward_transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_titles_points_required ON titles(points_required);
CREATE INDEX IF NOT EXISTS idx_badges_condition_type ON badges(condition_type);

-- ============================================
-- 13. ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS
ALTER TABLE user_rewards ENABLE ROW LEVEL SECURITY;
ALTER TABLE titles ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_titles ENABLE ROW LEVEL SECURITY;
ALTER TABLE badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE milestones ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_milestones ENABLE ROW LEVEL SECURITY;
ALTER TABLE avatar_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_avatar_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificates ENABLE ROW LEVEL SECURITY;
ALTER TABLE reward_transactions ENABLE ROW LEVEL SECURITY;

-- Users can view their own rewards
CREATE POLICY "Users can view own rewards"
  ON user_rewards FOR SELECT
  USING (auth.uid() = user_id);

-- Users can update their own rewards (via service)
CREATE POLICY "Users can update own rewards"
  ON user_rewards FOR UPDATE
  USING (auth.uid() = user_id);

-- Everyone can view titles (public)
CREATE POLICY "Everyone can view titles"
  ON titles FOR SELECT
  USING (true);

-- Users can view their own title history
CREATE POLICY "Users can view own titles"
  ON user_titles FOR SELECT
  USING (auth.uid() = user_id);

-- Everyone can view badges (public)
CREATE POLICY "Everyone can view badges"
  ON badges FOR SELECT
  USING (true);

-- Users can view their own badges
CREATE POLICY "Users can view own badges"
  ON user_badges FOR SELECT
  USING (auth.uid() = user_id);

-- Everyone can view milestones (public)
CREATE POLICY "Everyone can view milestones"
  ON milestones FOR SELECT
  USING (true);

-- Users can view their own milestones
CREATE POLICY "Users can view own milestones"
  ON user_milestones FOR SELECT
  USING (auth.uid() = user_id);

-- Everyone can view avatar items (public)
CREATE POLICY "Everyone can view avatar items"
  ON avatar_items FOR SELECT
  USING (is_active = true);

-- Users can view their own avatar items
CREATE POLICY "Users can view own avatar items"
  ON user_avatar_items FOR SELECT
  USING (auth.uid() = user_id);

-- Users can update their own avatar items
CREATE POLICY "Users can update own avatar items"
  ON user_avatar_items FOR UPDATE
  USING (auth.uid() = user_id);

-- Users can view their own certificates
CREATE POLICY "Users can view own certificates"
  ON certificates FOR SELECT
  USING (auth.uid() = user_id);

-- Users can view their own reward transactions
CREATE POLICY "Users can view own transactions"
  ON reward_transactions FOR SELECT
  USING (auth.uid() = user_id);

-- Admins can manage all tables
CREATE POLICY "Admins can manage all rewards"
  ON user_rewards FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'admin'
    )
  );

CREATE POLICY "Admins can manage all titles"
  ON titles FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'admin'
    )
  );

CREATE POLICY "Admins can manage all badges"
  ON badges FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'admin'
    )
  );

CREATE POLICY "Admins can manage all milestones"
  ON milestones FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'admin'
    )
  );

CREATE POLICY "Admins can manage all avatar items"
  ON avatar_items FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'admin'
    )
  );

-- ============================================
-- 14. INITIAL DATA (Default Titles)
-- ============================================
INSERT INTO titles (name, points_required, icon_name, color, description, display_order) VALUES
  ('Sign Rookie', 0, 'star_border', '#9E9E9E', 'Just starting your sign language journey!', 1),
  ('Sign Explorer', 500, 'explore', '#4CAF50', 'Exploring the world of sign language!', 2),
  ('Sign Master', 2000, 'military_tech', '#FF9800', 'Mastering sign language skills!', 3),
  ('Crown Gild', 5000, 'workspace_premium', '#FFD700', 'Golden achievement unlocked!', 4),
  ('Bronze Champion', 1000, 'looks_one', '#CD7F32', 'Bronze level champion!', 5)
ON CONFLICT (name) DO NOTHING;

-- ============================================
-- 15. FUNCTION: Initialize user rewards
-- ============================================
CREATE OR REPLACE FUNCTION initialize_user_rewards()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO user_rewards (user_id, current_title_id)
  VALUES (
    NEW.id,
    (SELECT id FROM titles WHERE points_required = 0 LIMIT 1)
  )
  ON CONFLICT (user_id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to initialize rewards when user is created
DROP TRIGGER IF EXISTS on_user_created_init_rewards ON users;
CREATE TRIGGER on_user_created_init_rewards
  AFTER INSERT ON users
  FOR EACH ROW
  EXECUTE FUNCTION initialize_user_rewards();

-- ============================================
-- 16. FUNCTION: Update user title based on points
-- ============================================
CREATE OR REPLACE FUNCTION update_user_title()
RETURNS TRIGGER AS $$
DECLARE
  new_title_id UUID;
BEGIN
  -- Find the highest title the user qualifies for
  SELECT id INTO new_title_id
  FROM titles
  WHERE points_required <= NEW.total_points
  ORDER BY points_required DESC
  LIMIT 1;

  -- Update current title if different
  IF new_title_id IS NOT NULL AND (NEW.current_title_id IS NULL OR NEW.current_title_id != new_title_id) THEN
    NEW.current_title_id := new_title_id;
    
    -- Record title achievement
    INSERT INTO user_titles (user_id, title_id)
    VALUES (NEW.user_id, new_title_id)
    ON CONFLICT (user_id, title_id) DO NOTHING;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to update title when points change
DROP TRIGGER IF EXISTS on_rewards_update_title ON user_rewards;
CREATE TRIGGER on_rewards_update_title
  BEFORE UPDATE ON user_rewards
  FOR EACH ROW
  WHEN (OLD.total_points IS DISTINCT FROM NEW.total_points)
  EXECUTE FUNCTION update_user_title();

