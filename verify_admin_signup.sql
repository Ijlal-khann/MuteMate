-- ============================================
-- VERIFY ADMIN SIGNUP IN SUPABASE
-- ============================================
-- This ensures the trigger properly creates admin profiles

-- Check if trigger exists and is working
SELECT 
  tgname AS trigger_name,
  tgtype,
  tgenabled
FROM pg_trigger 
WHERE tgname = 'on_auth_user_created';

-- Verify the trigger function handles all roles (child, parent, admin)
SELECT 
  proname AS function_name,
  prosrc AS function_source
FROM pg_proc 
WHERE proname = 'handle_new_user';

-- Update trigger function to ensure it handles admin role properly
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

-- Verify trigger is enabled
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_user();

-- Test query: Check all users in database (including admins)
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

-- Verify RLS allows viewing all users for admins
SELECT 
  schemaname,
  tablename,
  policyname,
  cmd,
  qual
FROM pg_policies 
WHERE tablename = 'users'
ORDER BY policyname;





