-- ============================================
-- ADD FLUTTERMOJI DATA COLUMN TO USER_AVATARS
-- ============================================

-- Add fluttermoji_data column to store customization JSON
ALTER TABLE user_avatars
ADD COLUMN IF NOT EXISTS fluttermoji_data JSONB;

-- Add comment for documentation
COMMENT ON COLUMN user_avatars.fluttermoji_data IS 'Stores Fluttermoji customization JSON data for emoji avatar';

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Fluttermoji data column added successfully!';
  RAISE NOTICE '📊 Users can now store emoji avatar customizations';
END $$;














