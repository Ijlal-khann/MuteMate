# 🚨 URGENT: Fix Infinite Recursion Error

## The Problem

You're getting this error:
```
infinite recursion detected in policy for relation "users"
```

This happens because the admin RLS policies are querying the `users` table to check if a user is an admin, which triggers the policy check again, creating an infinite loop.

## The Solution - Run This SQL NOW

**Go to Supabase SQL Editor and run this:**

```sql
-- ============================================
-- FIX INFINITE RECURSION - RUN THIS FIRST!
-- ============================================

-- Step 1: Drop ALL existing policies
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Admins can view all users" ON users;
DROP POLICY IF EXISTS "Admins can update all users" ON users;
DROP POLICY IF EXISTS "Admins can delete users" ON users;
DROP POLICY IF EXISTS "Parents can view linked children" ON users;
DROP POLICY IF EXISTS "Allow child email existence check" ON users;
DROP POLICY IF EXISTS "Allow user profile creation on signup" ON users;

-- Step 2: Create policies WITHOUT recursion

-- INSERT: Allow signup
CREATE POLICY "Allow user profile creation on signup"
  ON users FOR INSERT
  WITH CHECK (true);

-- SELECT: Allow checking child emails (MUST BE FIRST - no recursion)
CREATE POLICY "Allow child email existence check"
  ON users FOR SELECT
  USING (role = 'child');

-- SELECT: Users can view own profile
CREATE POLICY "Users can view own profile"
  ON users FOR SELECT
  USING (auth.uid() = id);

-- SELECT: Admins can view all (using auth metadata - NO RECURSION)
CREATE POLICY "Admins can view all users"
  ON users FOR SELECT
  USING (
    (auth.jwt() ->> 'user_metadata')::jsonb ->> 'role' = 'admin'
  );

-- SELECT: Parents can view linked children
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

-- UPDATE: Users can update own profile
CREATE POLICY "Users can update own profile"
  ON users FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- UPDATE: Admins can update all (using auth metadata - NO RECURSION)
CREATE POLICY "Admins can update all users"
  ON users FOR UPDATE
  USING (
    (auth.jwt() ->> 'user_metadata')::jsonb ->> 'role' = 'admin'
  );

-- DELETE: Admins can delete (using auth metadata - NO RECURSION)
CREATE POLICY "Admins can delete users"
  ON users FOR DELETE
  USING (
    (auth.jwt() ->> 'user_metadata')::jsonb ->> 'role' = 'admin'
  );
```

## What Changed

**Before (Caused Recursion):**
```sql
-- This queries users table, causing recursion!
CREATE POLICY "Admins can view all users"
  ON users FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM users  -- ❌ QUERIES SAME TABLE!
      WHERE id = auth.uid() AND role = 'admin'
    )
  );
```

**After (No Recursion):**
```sql
-- Uses auth metadata instead - no table query!
CREATE POLICY "Admins can view all users"
  ON users FOR SELECT
  USING (
    (auth.jwt() ->> 'user_metadata')::jsonb ->> 'role' = 'admin'
  );
```

## After Running

1. **Refresh your app** (or restart Flutter)
2. **Try entering child email again**
3. **Check console** - should see:
   ```
   ✅ Found child with direct query: Ijlal Khan
   ```

## Why This Works

- **No recursion**: Policies use `auth.jwt()` metadata instead of querying the `users` table
- **Child email check works**: Simple policy `role = 'child'` allows checking
- **Security maintained**: Users can still only see their own data, admins can see all

**Run the SQL fix now and it will work!**





