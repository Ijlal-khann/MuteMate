-- ============================================
-- UPDATE FLUTTERMOJI UNLOCKS TABLE FOR SHOP UI
-- ============================================
-- This script modifies the user_fluttermoji_item_unlocks table to support
-- direct fluttermoji unlocks without requiring avatar_items entries
-- Run this in your Supabase SQL Editor

-- Step 1: Make item_id nullable (remove NOT NULL constraint)
ALTER TABLE user_fluttermoji_item_unlocks 
  ALTER COLUMN item_id DROP NOT NULL;

-- Step 2: Remove the foreign key constraint (optional but recommended)
-- This allows unlocks without requiring entries in avatar_items table
ALTER TABLE user_fluttermoji_item_unlocks 
  DROP CONSTRAINT IF EXISTS user_fluttermoji_item_unlocks_item_id_fkey;

-- Step 3: Add a comment explaining the change
COMMENT ON COLUMN user_fluttermoji_item_unlocks.item_id IS 
  'Optional reference to avatar_items. NULL for direct fluttermoji unlocks via ShopUI.';

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Fluttermoji unlocks table updated successfully!';
  RAISE NOTICE '📊 item_id is now nullable - direct unlocks via unlock_key are supported';
END $$;











