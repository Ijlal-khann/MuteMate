-- ============================================
-- CREATE USER_CHARACTERS TABLE (Standalone)
-- ============================================
-- Run this SQL in your Supabase SQL Editor if user_characters table doesn't exist

-- ============================================
-- USER CHARACTERS TABLE (Purchased Characters)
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
-- INDEXES FOR PERFORMANCE
-- ============================================
CREATE INDEX IF NOT EXISTS idx_user_characters_user_id ON user_characters(user_id);
CREATE INDEX IF NOT EXISTS idx_user_characters_character_id ON user_characters(character_id);
CREATE INDEX IF NOT EXISTS idx_user_characters_is_selected ON user_characters(user_id, is_selected) WHERE is_selected = TRUE;

-- ============================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS
ALTER TABLE user_characters ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist (to avoid conflicts)
DROP POLICY IF EXISTS "Users can view own characters" ON user_characters;
DROP POLICY IF EXISTS "Users can purchase characters" ON user_characters;
DROP POLICY IF EXISTS "Users can update own characters" ON user_characters;
DROP POLICY IF EXISTS "Parents can view children's characters" ON user_characters;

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
-- HELPER FUNCTION: Ensure only one character is selected per user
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
-- VERIFY TABLE CREATION
-- ============================================
-- Run this to verify the table was created:
SELECT 
  table_name,
  column_name,
  data_type,
  is_nullable
FROM information_schema.columns
WHERE table_name = 'user_characters'
ORDER BY ordinal_position;










