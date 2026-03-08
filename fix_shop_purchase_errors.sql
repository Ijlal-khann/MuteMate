-- ===================================================
-- FIX SHOP PURCHASE ERRORS
-- ===================================================
-- This script fixes two issues:
-- 1. Changes unlock_key column from UUID to TEXT/VARCHAR
-- 2. Makes source_id nullable in reward_transactions (if needed)

-- ===================================================
-- FIX 1: Change unlock_key column type
-- ===================================================
-- The 'unlock_key' column was likely created as UUID,
-- but it stores strings like "hair_1", "eyes_0", etc.
ALTER TABLE user_fluttermoji_item_unlocks
  ALTER COLUMN unlock_key TYPE VARCHAR(100) USING unlock_key::TEXT;

-- Add a comment to the column for clarity
COMMENT ON COLUMN user_fluttermoji_item_unlocks.unlock_key IS
  'Unique key for fluttermoji item unlocks (e.g., "hair_0", "eyes_1").';

-- ===================================================
-- FIX 2: Make source_id nullable in reward_transactions
-- ===================================================
-- source_id should be nullable since we're using unlock_key strings
-- which are not UUIDs
ALTER TABLE reward_transactions
  ALTER COLUMN source_id DROP NOT NULL;

-- ===================================================
-- VERIFY CHANGES (Optional - run separately)
-- ===================================================
-- SELECT column_name, data_type, is_nullable 
-- FROM information_schema.columns
-- WHERE table_name = 'user_fluttermoji_item_unlocks' 
--   AND column_name = 'unlock_key';
--
-- SELECT column_name, data_type, is_nullable 
-- FROM information_schema.columns
-- WHERE table_name = 'reward_transactions' 
--   AND column_name = 'source_id';

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Shop purchase fixes applied successfully!';
  RAISE NOTICE '📊 unlock_key is now VARCHAR(100)';
  RAISE NOTICE '📊 source_id in reward_transactions is now nullable';
END $$;











