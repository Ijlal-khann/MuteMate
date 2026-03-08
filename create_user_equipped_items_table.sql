-- ============================================
-- CREATE USER_EQUIPPED_ITEMS TABLE
-- ============================================
-- Run this SQL in your Supabase SQL Editor
-- This table tracks currently equipped avatar items (clothing, accessories, etc.)

-- ============================================
-- USER EQUIPPED ITEMS TABLE (Currently Equipped)
-- ============================================
CREATE TABLE IF NOT EXISTS user_equipped_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES avatar_items(id) ON DELETE CASCADE,
  slot_type VARCHAR(50) NOT NULL, -- 'shirt', 'pants', 'hat', 'glasses', 'shoes', 'accessory'
  equipped_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, slot_type) -- Only one item per slot
);

-- ============================================
-- INDEXES FOR PERFORMANCE
-- ============================================
CREATE INDEX IF NOT EXISTS idx_user_equipped_items_user_id ON user_equipped_items(user_id);
CREATE INDEX IF NOT EXISTS idx_user_equipped_items_item_id ON user_equipped_items(item_id);
CREATE INDEX IF NOT EXISTS idx_user_equipped_items_slot_type ON user_equipped_items(slot_type);

-- ============================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS
ALTER TABLE user_equipped_items ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist (to avoid conflicts)
DROP POLICY IF EXISTS "Users can view own equipped items" ON user_equipped_items;
DROP POLICY IF EXISTS "Users can equip items" ON user_equipped_items;
DROP POLICY IF EXISTS "Users can unequip items" ON user_equipped_items;
DROP POLICY IF EXISTS "Parents can view children's equipped items" ON user_equipped_items;

-- User Equipped Items: Users can view their own equipped items
CREATE POLICY "Users can view own equipped items"
  ON user_equipped_items FOR SELECT
  USING (auth.uid() = user_id);

-- User Equipped Items: Users can equip items (INSERT)
CREATE POLICY "Users can equip items"
  ON user_equipped_items FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- User Equipped Items: Users can unequip items (UPDATE/DELETE)
CREATE POLICY "Users can unequip items"
  ON user_equipped_items FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own equipped items"
  ON user_equipped_items FOR DELETE
  USING (auth.uid() = user_id);

-- Parents can view their children's equipped items
CREATE POLICY "Parents can view children's equipped items"
  ON user_equipped_items FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM parent_child_links
      WHERE child_id = user_equipped_items.user_id
      AND parent_id = auth.uid()
    )
  );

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
WHERE table_name = 'user_equipped_items'
ORDER BY ordinal_position;










