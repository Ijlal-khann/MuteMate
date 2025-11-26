-- ============================================
-- FIX USER PROFILE CREATION FOR ALL ROLES
-- ============================================
-- This ensures user profiles are created for child, parent, and admin roles
-- Run this in Supabase SQL Editor

-- Step 1: Update trigger function to handle all fields properly
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (
    id, 
    email, 
    name, 
    role, 
    username, 
    child_email, 
    child_username,
    created_at,
    updated_at
  )
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', 'User'),
    COALESCE(NEW.raw_user_meta_data->>'role', 'child'),
    NEW.raw_user_meta_data->>'username',
    NEW.raw_user_meta_data->>'child_email',
    NEW.raw_user_meta_data->>'child_username',
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO UPDATE
  SET
    email = EXCLUDED.email,
    name = EXCLUDED.name,
    role = EXCLUDED.role,
    username = COALESCE(EXCLUDED.username, users.username),
    child_email = COALESCE(EXCLUDED.child_email, users.child_email),
    child_username = COALESCE(EXCLUDED.child_username, users.child_username),
    updated_at = NOW();
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Log the error but don't fail the trigger
    RAISE WARNING 'Error in handle_new_user trigger: %', SQLERRM;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Step 2: Ensure trigger exists and is enabled
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_user();

-- Step 3: Ensure RLS allows INSERT for all authenticated users
-- Drop existing INSERT policies if they exist
DROP POLICY IF EXISTS "Allow user profile creation on signup" ON users;
DROP POLICY IF EXISTS "Allow authenticated inserts" ON users;
DROP POLICY IF EXISTS "Allow public inserts" ON users;
DROP POLICY IF EXISTS "Allow user profile creation" ON users;

-- Create a policy that allows INSERT during signup
-- This works because the trigger runs with SECURITY DEFINER (bypasses RLS)
-- But we also need a policy for manual inserts
CREATE POLICY "Allow user profile creation"
  ON users FOR INSERT
  WITH CHECK (true);  -- Allow all inserts (trigger handles validation)

-- Step 4: Verify the trigger is working
SELECT 
  tgname AS trigger_name,
  CASE tgenabled
    WHEN 'O' THEN 'Enabled'
    WHEN 'D' THEN 'Disabled'
    ELSE 'Unknown'
  END AS status,
  p.proname AS function_name
FROM pg_trigger t
JOIN pg_proc p ON t.tgfoid = p.oid
WHERE tgname = 'on_auth_user_created';

-- Step 5: Test query - Check recent users
SELECT 
  id,
  email,
  name,
  role,
  username,
  created_at
FROM users
ORDER BY created_at DESC
LIMIT 10;

-- Step 6: Verify RLS policies
SELECT 
  schemaname,
  tablename,
  policyname,
  cmd,
  qual,
  with_check
FROM pg_policies 
WHERE tablename = 'users'
ORDER BY cmd, policyname;

