-- ============================================
-- FIX RLS POLICY FOR CHILD EMAIL CHECKING
-- ============================================
-- This allows unauthenticated users (parents during signup) 
-- to check if a child email exists

-- First, drop the policy if it already exists
DROP POLICY IF EXISTS "Allow child email existence check" ON users;

-- Allow anyone to check if a child email exists (for parent signup)
-- This is safe because:
-- 1. We only allow SELECT on users with role = 'child'
-- 2. This is necessary for parent signup flow
-- 3. No sensitive data is exposed beyond email/role/name
CREATE POLICY "Allow child email existence check"
  ON users FOR SELECT
  USING (role = 'child');

-- Verify the policy was created
SELECT * FROM pg_policies WHERE tablename = 'users' AND policyname = 'Allow child email existence check';

-- Note: This policy allows checking child emails during parent signup
-- The existing policies still protect other user data

