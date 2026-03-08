-- ============================================
-- FIX FOREIGN KEY CONSTRAINT ISSUE
-- ============================================
-- This addresses the issue where user profile creation fails
-- because the auth user doesn't exist in auth.users yet

-- Step 1: Check if email confirmation is required
-- Go to Supabase Dashboard → Authentication → Settings
-- And DISABLE "Enable email confirmations" for testing

-- Step 2: Verify the foreign key constraint exists and is correct
SELECT
    tc.constraint_name,
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS foreign_table_name,
    ccu.column_name AS foreign_column_name
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
    ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage AS ccu
    ON ccu.constraint_name = tc.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY'
    AND tc.table_name = 'users'
    AND tc.constraint_name = 'users_id_fkey';

-- Step 3: Ensure the trigger function handles errors gracefully
-- (Already done in fix_user_profile_creation.sql)

-- Step 4: Check auth.users table structure
-- This query will show if there are any issues with auth.users
SELECT COUNT(*) as total_auth_users
FROM auth.users;

-- Step 5: Verify trigger is working
SELECT 
  tgname AS trigger_name,
  CASE tgenabled
    WHEN 'O' THEN 'Enabled'
    WHEN 'D' THEN 'Disabled'
    ELSE 'Unknown'
  END AS status
FROM pg_trigger
WHERE tgname = 'on_auth_user_created';

-- IMPORTANT: The foreign key constraint error usually means:
-- 1. Email confirmation is required and email isn't confirmed yet
-- 2. The auth user creation is delayed/async
-- 3. The trigger isn't firing properly
--
-- SOLUTION: Disable email confirmation in Supabase Dashboard:
-- Authentication → Settings → "Enable email confirmations" → OFF










