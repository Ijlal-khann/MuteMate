-- ============================================
-- FIX INFINITE RECURSION IN RLS POLICIES
-- ============================================
-- The error "infinite recursion detected in policy" happens when
-- a policy queries the same table it's protecting, causing a loop.

-- Step 1: Drop all existing policies on users table
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Admins can view all users" ON users;
DROP POLICY IF EXISTS "Admins can update all users" ON users;
DROP POLICY IF EXISTS "Admins can delete users" ON users;
DROP POLICY IF EXISTS "Parents can view linked children" ON users;
DROP POLICY IF EXISTS "Allow child email existence check" ON users;
DROP POLICY IF EXISTS "Allow user profile creation on signup" ON users;

-- ============================================
-- INSERT POLICIES (MUST BE FIRST)
-- ============================================

-- Allow inserts during signup (for the trigger)
CREATE POLICY "Allow user profile creation on signup"
  ON users FOR INSERT
  WITH CHECK (true);

-- ============================================
-- SELECT POLICIES (FIXED - NO RECURSION)
-- ============================================

-- Allow checking child emails (for parent signup) - NO RECURSION
-- This must come FIRST and be simple
CREATE POLICY "Allow child email existence check"
  ON users FOR SELECT
  USING (role = 'child');

-- Users can read their own profile - uses auth.uid() directly (no recursion)
CREATE POLICY "Users can view own profile"
  ON users FOR SELECT
  USING (auth.uid() = id);

-- Admins can view all users - FIXED to avoid recursion
-- Instead of checking users table, check auth metadata
CREATE POLICY "Admins can view all users"
  ON users FOR SELECT
  USING (
    -- Check auth metadata instead of querying users table
    (auth.jwt() ->> 'user_metadata')::jsonb ->> 'role' = 'admin'
  );

-- Parents can view their linked children - uses parent_child_links (no recursion)
CREATE POLICY "Parents can view linked children"
  ON users FOR SELECT
  USING (
    role = 'child' AND
    EXISTS (
      SELECT 1 FROM parent_child_links
      WHERE child_id = users.id
      AND parent_id = auth.uid()
    )
  );

-- ============================================
-- UPDATE POLICIES
-- ============================================

-- Users can update their own profile
CREATE POLICY "Users can update own profile"
  ON users FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Admins can update all users - FIXED to avoid recursion
CREATE POLICY "Admins can update all users"
  ON users FOR UPDATE
  USING (
    (auth.jwt() ->> 'user_metadata')::jsonb ->> 'role' = 'admin'
  );

-- ============================================
-- DELETE POLICIES
-- ============================================

-- Admins can delete users - FIXED to avoid recursion
CREATE POLICY "Admins can delete users"
  ON users FOR DELETE
  USING (
    (auth.jwt() ->> 'user_metadata')::jsonb ->> 'role' = 'admin'
  );

-- ============================================
-- VERIFY POLICIES
-- ============================================
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual
FROM pg_policies 
WHERE tablename = 'users'
ORDER BY policyname;





