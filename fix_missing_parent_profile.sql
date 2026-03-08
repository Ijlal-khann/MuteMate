-- ============================================
-- FIX MISSING PARENT PROFILE
-- ============================================
-- This script fixes parents that are in auth.users but not in public.users
-- Run this in Supabase SQL Editor

-- Step 1: Find parents in auth.users without profiles
SELECT 
  au.id,
  au.email,
  au.raw_user_meta_data->>'name' as name,
  au.raw_user_meta_data->>'role' as role,
  au.raw_user_meta_data->>'child_email' as child_email,
  au.created_at
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL
  AND (au.raw_user_meta_data->>'role' = 'parent' OR au.raw_user_meta_data->>'role' = 'admin' OR au.raw_user_meta_data->>'role' = 'child')
ORDER BY au.created_at DESC;

-- Step 2: Manually create missing profiles
-- Replace the values below with actual data from Step 1 query
-- This creates profiles for users that exist in auth.users but not in public.users

DO $$
DECLARE
  auth_user RECORD;
BEGIN
  -- Loop through all auth users without profiles
  FOR auth_user IN 
    SELECT 
      au.id,
      au.email,
      COALESCE(au.raw_user_meta_data->>'name', 'User') as name,
      COALESCE(au.raw_user_meta_data->>'role', 'child') as role,
      au.raw_user_meta_data->>'username' as username,
      au.raw_user_meta_data->>'child_email' as child_email,
      au.raw_user_meta_data->>'child_username' as child_username,
      au.created_at
    FROM auth.users au
    LEFT JOIN public.users pu ON au.id = pu.id
    WHERE pu.id IS NULL
  LOOP
    -- Insert the missing profile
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
      auth_user.id,
      COALESCE(auth_user.email, ''),
      auth_user.name,
      auth_user.role,
      auth_user.username,
      auth_user.child_email,
      auth_user.child_username,
      FALSE,
      '{}'::jsonb,
      auth_user.created_at,
      NOW()
    )
    ON CONFLICT (id) DO NOTHING;
    
    RAISE NOTICE 'Created profile for user: % (%, %)', auth_user.email, auth_user.name, auth_user.role;
  END LOOP;
END $$;

-- Step 3: Verify all users now have profiles
SELECT 
  'Auth users' as source,
  COUNT(*) as count
FROM auth.users
UNION ALL
SELECT 
  'Public users' as source,
  COUNT(*) as count
FROM public.users;

-- Step 4: Check for any remaining missing profiles
SELECT 
  COUNT(*) as missing_profiles
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL;

-- If missing_profiles is 0, all users have profiles! ✅










