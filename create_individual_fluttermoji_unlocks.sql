-- ============================================
-- INDIVIDUAL FLUTTERMOJI ITEM UNLOCK SYSTEM
-- ============================================
-- Tracks individual customization items purchased (not category packs)

-- Drop old table if exists (if you want to recreate)
-- DROP TABLE IF EXISTS user_fluttermoji_unlocks CASCADE;

-- Create table for individual item unlocks
CREATE TABLE IF NOT EXISTS user_fluttermoji_item_unlocks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES avatar_items(id) ON DELETE CASCADE,
  unlock_key VARCHAR(100) NOT NULL, -- e.g., 'curly_hair', 'big_eyes', 'happy_smile'
  category VARCHAR(50) NOT NULL, -- 'hair', 'eyes', 'mouth', 'accessories', 'skin_tone'
  unlocked_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, unlock_key)
);

-- Index for faster lookups
CREATE INDEX IF NOT EXISTS idx_user_fluttermoji_item_unlocks_user_id 
  ON user_fluttermoji_item_unlocks(user_id);
CREATE INDEX IF NOT EXISTS idx_user_fluttermoji_item_unlocks_category 
  ON user_fluttermoji_item_unlocks(category);
CREATE INDEX IF NOT EXISTS idx_user_fluttermoji_item_unlocks_item_id 
  ON user_fluttermoji_item_unlocks(item_id);

-- Enable RLS
ALTER TABLE user_fluttermoji_item_unlocks ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Users can view their own item unlocks"
  ON user_fluttermoji_item_unlocks
  FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own item unlocks"
  ON user_fluttermoji_item_unlocks
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own item unlocks"
  ON user_fluttermoji_item_unlocks
  FOR UPDATE
  USING (auth.uid() = user_id);

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Individual Fluttermoji item unlocks table created successfully!';
  RAISE NOTICE '📊 Users can now unlock individual customization items via shop';
END $$;














