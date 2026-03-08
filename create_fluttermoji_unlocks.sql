-- ============================================
-- FLUTTERMOJI UNLOCK SYSTEM
-- ============================================
-- Table to track which Fluttermoji customization options users have unlocked

CREATE TABLE IF NOT EXISTS user_fluttermoji_unlocks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  unlock_type VARCHAR(50) NOT NULL, -- 'hair', 'eyes', 'mouth', 'accessories', 'skin_tone', 'full_access'
  unlocked_at TIMESTAMP DEFAULT NOW(),
  purchased_item_id UUID REFERENCES avatar_items(id) ON DELETE SET NULL,
  UNIQUE(user_id, unlock_type)
);

-- Index for faster lookups
CREATE INDEX IF NOT EXISTS idx_user_fluttermoji_unlocks_user_id ON user_fluttermoji_unlocks(user_id);
CREATE INDEX IF NOT EXISTS idx_user_fluttermoji_unlocks_type ON user_fluttermoji_unlocks(unlock_type);

-- Enable RLS
ALTER TABLE user_fluttermoji_unlocks ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Users can view their own unlocks"
  ON user_fluttermoji_unlocks
  FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own unlocks"
  ON user_fluttermoji_unlocks
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own unlocks"
  ON user_fluttermoji_unlocks
  FOR UPDATE
  USING (auth.uid() = user_id);

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Fluttermoji unlocks table created successfully!';
  RAISE NOTICE '📊 Users can now unlock customization options via shop';
END $$;














