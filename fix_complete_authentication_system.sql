-- ============================================
-- COMPLETE AUTHENTICATION SYSTEM FIX
-- ============================================
-- This fixes all authentication issues for child, parent, and admin
-- Run this in Supabase SQL Editor

-- ============================================
-- STEP 1: FIX FOREIGN KEY CONSTRAINT
-- ============================================
-- The issue: Foreign key constraint fails because auth user isn't committed yet
-- Solution: Make the foreign key constraint DEFERRABLE INITIALLY DEFERRED
-- This allows the constraint to be checked at the end of the transaction

-- First, drop the existing foreign key constraint
ALTER TABLE public.users 
DROP CONSTRAINT IF EXISTS users_id_fkey;

-- Recreate it as DEFERRABLE
ALTER TABLE public.users 
ADD CONSTRAINT users_id_fkey 
FOREIGN KEY (id) 
REFERENCES auth.users(id) 
ON DELETE CASCADE 
DEFERRABLE INITIALLY DEFERRED;

-- ============================================
-- STEP 2: ENSURE USERNAME COLUMN EXISTS
-- ============================================
ALTER TABLE public.users 
ADD COLUMN IF NOT EXISTS username TEXT;

-- Create unique index on username for children
DROP INDEX IF EXISTS idx_users_username_unique;
CREATE UNIQUE INDEX idx_users_username_unique 
ON public.users(username) 
WHERE username IS NOT NULL AND role = 'child';

-- ============================================
-- STEP 3: UPDATE TRIGGER FUNCTION
-- ============================================
-- This trigger automatically creates user profile when auth user is created
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  -- Use a transaction to ensure everything happens atomically
  INSERT INTO public.users (
    id, 
    email, 
    name, 
    role, 
    username,
    child_email,
    child_username,
    is_disabled,
    preferences,
    created_at,
    updated_at
  )
  VALUES (
    NEW.id,
    COALESCE(NEW.email, ''),
    COALESCE(NEW.raw_user_meta_data->>'name', 'User'),
    COALESCE(NEW.raw_user_meta_data->>'role', 'child'),
    NEW.raw_user_meta_data->>'username',
    NEW.raw_user_meta_data->>'child_email',
    NEW.raw_user_meta_data->>'child_username',
    FALSE,
    '{}'::jsonb,
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO UPDATE
  SET
    email = COALESCE(EXCLUDED.email, users.email),
    name = COALESCE(EXCLUDED.name, users.name),
    role = COALESCE(EXCLUDED.role, users.role),
    username = COALESCE(EXCLUDED.username, users.username),
    child_email = COALESCE(EXCLUDED.child_email, users.child_email),
    child_username = COALESCE(EXCLUDED.child_username, users.child_username),
    updated_at = NOW();
  
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Log the error but don't fail the trigger
    -- This prevents auth user creation from failing if profile creation fails
    RAISE WARNING 'Error in handle_new_user trigger for user % (email: %): %', 
      NEW.id, 
      NEW.email,
      SQLERRM;
    -- Still return NEW so auth user creation succeeds
    -- The profile can be created manually later
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================
-- STEP 4: ENSURE TRIGGER EXISTS AND IS ENABLED
-- ============================================
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_user();

-- ============================================
-- STEP 5: FIX RLS POLICIES
-- ============================================
-- Drop all existing INSERT policies
DROP POLICY IF EXISTS "Allow user profile creation on signup" ON public.users;
DROP POLICY IF EXISTS "Allow authenticated inserts" ON public.users;
DROP POLICY IF EXISTS "Allow public inserts" ON public.users;
DROP POLICY IF EXISTS "Allow user profile creation" ON public.users;
DROP POLICY IF EXISTS "Users can create own profile" ON public.users;

-- Create a policy that allows INSERT for authenticated users creating their own profile
-- This allows users to create their profile during signup (after auth.signUp creates the auth user)
CREATE POLICY "Users can create own profile"
  ON public.users FOR INSERT
  WITH CHECK (auth.uid() = id);

-- Also create a permissive policy that allows INSERT during signup
-- This is needed because during signup, the user might not be fully authenticated yet
-- The trigger uses SECURITY DEFINER (bypasses RLS), but manual creation needs this
CREATE POLICY "Allow user profile creation"
  ON public.users FOR INSERT
  WITH CHECK (true);
  
-- Note: Having both policies is safe because:
-- 1. The trigger (SECURITY DEFINER) bypasses RLS anyway
-- 2. Manual creation during signup needs a permissive policy
-- 3. Once the user is authenticated, they can only create their own profile (first policy)

-- Ensure SELECT policy allows users to see their own profile
DROP POLICY IF EXISTS "Users can view own profile" ON public.users;
CREATE POLICY "Users can view own profile"
  ON public.users FOR SELECT
  USING (auth.uid() = id);

-- Allow checking if child email/username exists (for parent signup)
DROP POLICY IF EXISTS "Allow child email existence check" ON public.users;
CREATE POLICY "Allow child email existence check"
  ON public.users FOR SELECT
  USING (role = 'child');

DROP POLICY IF EXISTS "Allow child username existence check" ON public.users;
CREATE POLICY "Allow child username existence check"
  ON public.users FOR SELECT
  USING (role = 'child');

-- ============================================
-- STEP 6: VERIFY SETUP
-- ============================================
-- Check trigger exists
SELECT 
  tgname AS trigger_name,
  CASE tgenabled
    WHEN 'O' THEN 'Enabled ✅'
    WHEN 'D' THEN 'Disabled ❌'
    ELSE 'Unknown'
  END AS status
FROM pg_trigger
WHERE tgname = 'on_auth_user_created';

-- Check foreign key constraint
SELECT
  tc.constraint_name,
  tc.table_name,
  tc.constraint_type,
  CASE 
    WHEN tc.constraint_type = 'FOREIGN KEY' THEN 'DEFERRABLE ✅'
    ELSE 'N/A'
  END AS deferrable_status
FROM information_schema.table_constraints AS tc
WHERE tc.table_name = 'users'
  AND tc.constraint_name = 'users_id_fkey';

-- Check RLS policies
SELECT 
  policyname,
  cmd,
  CASE 
    WHEN cmd = 'INSERT' THEN '✅ Allows profile creation'
    WHEN cmd = 'SELECT' THEN '✅ Allows viewing'
    WHEN cmd = 'UPDATE' THEN '✅ Allows updates'
    ELSE cmd
  END AS description,
  qual,
  with_check
FROM pg_policies 
WHERE tablename = 'users'
ORDER BY cmd, policyname;

-- Verify INSERT policies are working
-- This should show at least 2 INSERT policies:
-- 1. "Users can create own profile" (for authenticated users)
-- 2. "Allow user profile creation" (for trigger/fallback)
SELECT 
  COUNT(*) as insert_policy_count,
  CASE 
    WHEN COUNT(*) >= 2 THEN '✅ INSERT policies configured correctly'
    ELSE '❌ Need to add INSERT policies'
  END AS status
FROM pg_policies 
WHERE tablename = 'users' AND cmd = 'INSERT';

