-- ============================================
-- SAFELY DELETE USER FROM SUPABASE
-- ============================================
-- This script safely deletes a user and all related data
-- Replace 'YOUR_USER_EMAIL' with the actual email you want to delete
-- Run this in Supabase SQL Editor

-- ============================================
-- STEP 1: Find the user ID
-- ============================================
-- First, find the user you want to delete
-- Replace 'ijlalkhann6@gmail.com' with the email you want to delete
SELECT 
  id,
  email,
  raw_user_meta_data->>'name' as name,
  raw_user_meta_data->>'role' as role,
  created_at
FROM auth.users
WHERE email = 'ijlalkhann6@gmail.com';

-- ============================================
-- STEP 2: Check what data exists for this user
-- ============================================
-- This shows all related data that will be deleted
-- Replace the UUID below with the actual user ID from Step 1
DO $$
DECLARE
  user_id_to_delete UUID := '0a2ffe92-1974-42b1-b24c-c244586cf066'; -- Replace with actual user ID
BEGIN
  RAISE NOTICE 'Checking data for user: %', user_id_to_delete;
  
  -- Check users table
  RAISE NOTICE 'Users table: % rows', (SELECT COUNT(*) FROM public.users WHERE id = user_id_to_delete);
  
  -- Check parent_child_links
  RAISE NOTICE 'Parent-child links (as parent): % rows', (SELECT COUNT(*) FROM public.parent_child_links WHERE parent_id = user_id_to_delete);
  RAISE NOTICE 'Parent-child links (as child): % rows', (SELECT COUNT(*) FROM public.parent_child_links WHERE child_id = user_id_to_delete);
  
  -- Check user_characters
  RAISE NOTICE 'User characters: % rows', (SELECT COUNT(*) FROM public.user_characters WHERE user_id = user_id_to_delete);
  
  -- Check user_equipped_items
  RAISE NOTICE 'User equipped items: % rows', (SELECT COUNT(*) FROM public.user_equipped_items WHERE user_id = user_id_to_delete);
  
  -- Check user_rewards
  RAISE NOTICE 'User rewards: % rows', (SELECT COUNT(*) FROM public.user_rewards WHERE user_id = user_id_to_delete);
  
  -- Check pending_rewards
  RAISE NOTICE 'Pending rewards: % rows', (SELECT COUNT(*) FROM public.pending_rewards WHERE user_id = user_id_to_delete);
END $$;

-- ============================================
-- STEP 3: Delete the user (CASCADE will handle related data)
-- ============================================
-- WARNING: This will permanently delete the user and all related data!
-- Make sure you have the correct email/user ID before running this

-- Option A: Delete by email (recommended)
DELETE FROM auth.users
WHERE email = 'ijlalkhann6@gmail.com';

-- Option B: Delete by user ID (if you know the exact ID)
-- DELETE FROM auth.users
-- WHERE id = '0a2ffe92-1974-42b1-b24c-c244586cf066';

-- ============================================
-- STEP 4: Verify deletion
-- ============================================
-- Check if user was deleted
SELECT 
  CASE 
    WHEN COUNT(*) = 0 THEN '✅ User deleted successfully'
    ELSE '❌ User still exists'
  END as deletion_status
FROM auth.users
WHERE email = 'ijlalkhann6@gmail.com';

-- Check if profile was also deleted (should be automatic due to CASCADE)
SELECT 
  CASE 
    WHEN COUNT(*) = 0 THEN '✅ Profile deleted successfully'
    ELSE '❌ Profile still exists (may need manual cleanup)'
  END as profile_deletion_status
FROM public.users
WHERE email = 'ijlalkhann6@gmail.com';

-- ============================================
-- STEP 5: Manual cleanup (if needed)
-- ============================================
-- If the profile wasn't deleted automatically, delete it manually
-- Replace the email with the one you want to delete
DELETE FROM public.users
WHERE email = 'ijlalkhann6@gmail.com'
  AND id NOT IN (SELECT id FROM auth.users);

-- ============================================
-- ALTERNATIVE: Delete all related data first, then user
-- ============================================
-- If CASCADE doesn't work, use this approach:
-- Replace 'USER_ID_HERE' with the actual user ID

/*
DO $$
DECLARE
  user_id_to_delete UUID := 'USER_ID_HERE'; -- Replace with actual user ID
BEGIN
  -- Delete from child tables first (if CASCADE doesn't work)
  DELETE FROM public.user_characters WHERE user_id = user_id_to_delete;
  DELETE FROM public.user_equipped_items WHERE user_id = user_id_to_delete;
  DELETE FROM public.user_rewards WHERE user_id = user_id_to_delete;
  DELETE FROM public.pending_rewards WHERE user_id = user_id_to_delete;
  DELETE FROM public.parent_child_links WHERE parent_id = user_id_to_delete OR child_id = user_id_to_delete;
  DELETE FROM public.users WHERE id = user_id_to_delete;
  DELETE FROM auth.users WHERE id = user_id_to_delete;
  
  RAISE NOTICE 'User and all related data deleted successfully';
END $$;
*/










