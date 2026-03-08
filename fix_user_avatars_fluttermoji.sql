-- ============================================
-- FIX USER_AVATARS TABLE FOR FLUTTERMOJI
-- ============================================
-- This ensures the user_avatars table has:
-- 1. fluttermoji_data JSONB column
-- 2. Proper RLS policies for INSERT and UPDATE
-- Run this in your Supabase SQL Editor

-- ============================================
-- 1. ADD FLUTTERMOJI_DATA COLUMN (if missing)
-- ============================================
ALTER TABLE user_avatars
ADD COLUMN IF NOT EXISTS fluttermoji_data JSONB;

-- Add updated_at column if missing (for tracking updates)
ALTER TABLE user_avatars
ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

-- Add comment for documentation
COMMENT ON COLUMN user_avatars.fluttermoji_data IS 'Stores Fluttermoji customization JSON data for emoji avatar';

-- ============================================
-- 2. ENABLE RLS (if not already enabled)
-- ============================================
ALTER TABLE user_avatars ENABLE ROW LEVEL SECURITY;

-- ============================================
-- 3. DROP EXISTING POLICIES (to recreate them)
-- ============================================
DROP POLICY IF EXISTS "Users can view their own avatar" ON user_avatars;
DROP POLICY IF EXISTS "Users can insert their own avatar" ON user_avatars;
DROP POLICY IF EXISTS "Users can update their own avatar" ON user_avatars;
DROP POLICY IF EXISTS "Users can view own avatar" ON user_avatars;
DROP POLICY IF EXISTS "Users can insert own avatar" ON user_avatars;
DROP POLICY IF EXISTS "Users can update own avatar" ON user_avatars;

-- ============================================
-- 4. CREATE RLS POLICIES
-- ============================================

-- Users can SELECT their own avatar
CREATE POLICY "Users can view own avatar"
  ON user_avatars FOR SELECT
  USING (auth.uid() = user_id);

-- Users can INSERT their own avatar
CREATE POLICY "Users can insert own avatar"
  ON user_avatars FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Users can UPDATE their own avatar
CREATE POLICY "Users can update own avatar"
  ON user_avatars FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- ============================================
-- 5. VERIFY TABLE STRUCTURE
-- ============================================
-- This query will show the table structure
SELECT 
  column_name, 
  data_type, 
  is_nullable,
  column_default
FROM information_schema.columns
WHERE table_name = 'user_avatars'
ORDER BY ordinal_position;

-- ============================================
-- SUCCESS MESSAGE
-- ============================================
DO $$
BEGIN
  RAISE NOTICE '✅ user_avatars table configured for Fluttermoji!';
  RAISE NOTICE '📊 fluttermoji_data column: Added';
  RAISE NOTICE '🔒 RLS policies: Created';
  RAISE NOTICE '👉 Users can now save Fluttermoji customizations';
END $$;











