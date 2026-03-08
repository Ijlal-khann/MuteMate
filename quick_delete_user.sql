-- ============================================
-- QUICK DELETE USER: ijlalkhann6@gmail.com
-- ============================================
-- This will delete the user with email ijlalkhann6@gmail.com
-- Run this in Supabase SQL Editor

-- Step 1: Delete from auth.users (this will CASCADE delete from public.users)
DELETE FROM auth.users
WHERE email = 'ijlalkhann6@gmail.com';

-- Step 2: Verify deletion
SELECT 
  CASE 
    WHEN COUNT(*) = 0 THEN '✅ User deleted successfully'
    ELSE '❌ User still exists - check email spelling'
  END as status
FROM auth.users
WHERE email = 'ijlalkhann6@gmail.com';

-- If the above shows "User still exists", try with different case:
-- DELETE FROM auth.users WHERE LOWER(email) = LOWER('ijlalkhann6@gmail.com');










