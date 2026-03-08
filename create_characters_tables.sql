-- ============================================
-- CHARACTERS & USER CHARACTERS TABLES
-- ============================================
-- Run this SQL in your Supabase SQL Editor
-- This creates tables for cartoon character avatars in the shop

-- ============================================
-- 1. CHARACTERS TABLE (Available Character Avatars)
-- ============================================
CREATE TABLE IF NOT EXISTS characters (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL, -- Display name (e.g., "Hero Character", "Wizard")
  description TEXT,
  image_name TEXT NOT NULL, -- Filename in assets (e.g., "character_hero_01" without extension)
  price_coins INTEGER DEFAULT 0, -- Price if currency_type is 'points'
  price_gems INTEGER DEFAULT 0, -- Price if currency_type is 'gems'
  currency_type TEXT NOT NULL CHECK (currency_type IN ('points', 'gems')), -- Which currency this character uses
  is_active BOOLEAN DEFAULT TRUE,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- 2. USER CHARACTERS TABLE (Purchased Characters)
-- ============================================
CREATE TABLE IF NOT EXISTS user_characters (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  purchased_at TIMESTAMPTZ DEFAULT NOW(),
  purchase_price_coins INTEGER DEFAULT 0, -- Price paid in coins
  purchase_price_gems INTEGER DEFAULT 0, -- Price paid in gems
  is_selected BOOLEAN DEFAULT FALSE, -- Whether this is the user's currently selected character
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, character_id) -- Prevent duplicate purchases
);

-- ============================================
-- 3. INDEXES FOR PERFORMANCE
-- ============================================
CREATE INDEX IF NOT EXISTS idx_characters_currency_type ON characters(currency_type);
CREATE INDEX IF NOT EXISTS idx_characters_is_active ON characters(is_active);
CREATE INDEX IF NOT EXISTS idx_characters_display_order ON characters(display_order);
CREATE INDEX IF NOT EXISTS idx_user_characters_user_id ON user_characters(user_id);
CREATE INDEX IF NOT EXISTS idx_user_characters_character_id ON user_characters(character_id);
CREATE INDEX IF NOT EXISTS idx_user_characters_is_selected ON user_characters(user_id, is_selected) WHERE is_selected = TRUE;

-- ============================================
-- 4. ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS
ALTER TABLE characters ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_characters ENABLE ROW LEVEL SECURITY;

-- Characters: Everyone can view active characters
CREATE POLICY "Anyone can view active characters"
  ON characters FOR SELECT
  USING (is_active = TRUE);

-- Characters: Only admins can insert/update/delete
CREATE POLICY "Admins can manage characters"
  ON characters FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- User Characters: Users can view their own purchased characters
CREATE POLICY "Users can view own characters"
  ON user_characters FOR SELECT
  USING (auth.uid() = user_id);

-- User Characters: Users can insert their own purchases
CREATE POLICY "Users can purchase characters"
  ON user_characters FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- User Characters: Users can update their own characters (e.g., select/deselect)
CREATE POLICY "Users can update own characters"
  ON user_characters FOR UPDATE
  USING (auth.uid() = user_id);

-- Parents can view their children's characters
CREATE POLICY "Parents can view children's characters"
  ON user_characters FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM parent_child_links
      WHERE child_id = user_characters.user_id
      AND parent_id = auth.uid()
    )
  );

-- ============================================
-- 5. HELPER FUNCTION: Ensure only one character is selected per user
-- ============================================
CREATE OR REPLACE FUNCTION ensure_single_selected_character()
RETURNS TRIGGER AS $$
BEGIN
  -- If setting is_selected to TRUE, unselect all other characters for this user
  IF NEW.is_selected = TRUE THEN
    UPDATE user_characters
    SET is_selected = FALSE
    WHERE user_id = NEW.user_id
      AND id != NEW.id
      AND is_selected = TRUE;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger to enforce single selected character
DROP TRIGGER IF EXISTS trigger_single_selected_character ON user_characters;
CREATE TRIGGER trigger_single_selected_character
  BEFORE INSERT OR UPDATE ON user_characters
  FOR EACH ROW
  EXECUTE FUNCTION ensure_single_selected_character();

-- ============================================
-- 6. COMMENTS FOR DOCUMENTATION
-- ============================================
COMMENT ON TABLE characters IS 'Available cartoon character avatars that can be purchased in the shop';
COMMENT ON TABLE user_characters IS 'Characters purchased by users, tracks purchase history and selection status';
COMMENT ON COLUMN characters.image_name IS 'Filename in assets folder (without extension), e.g., "character_hero_01"';
COMMENT ON COLUMN characters.currency_type IS 'Either "points" or "gems" - determines which currency is used for purchase';
COMMENT ON COLUMN user_characters.is_selected IS 'Whether this character is currently selected as the user''s avatar';










