-- ============================================
-- ENSURE ADMIN SIGNUP SAVES TO SUPABASE
-- ============================================
-- Run this to verify and fix admin signup in database

-- Step 1: Update trigger function to handle all roles (child, parent, admin)
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, name, role, username, child_email, child_username)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', 'User'),
    COALESCE(NEW.raw_user_meta_data->>'role', 'child'),
    NEW.raw_user_meta_data->>'username',
    NEW.raw_user_meta_data->>'child_email',
    NEW.raw_user_meta_data->>'child_username'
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
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Step 2: Ensure trigger exists and is enabled
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_user();

-- Step 3: Verify RLS allows admin profile creation
-- The INSERT policy should already allow this, but let's verify
SELECT 
  schemaname,
  tablename,
  policyname,
  cmd,
  qual
FROM pg_policies 
WHERE tablename = 'users' AND cmd = 'INSERT';

-- Step 4: Test - Check if any admins exist
SELECT 
  id,
  email,
  name,
  role,
  created_at
FROM users
WHERE role = 'admin'
ORDER BY created_at DESC;

-- Step 5: Verify the trigger is working
-- This query shows the trigger details
SELECT 
  t.tgname AS trigger_name,
  t.tgenabled AS enabled,
  p.proname AS function_name
FROM pg_trigger t
JOIN pg_proc p ON t.tgfoid = p.oid
WHERE t.tgname = 'on_auth_user_created';





