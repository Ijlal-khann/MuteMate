# 🔧 Fix Child Email Not Found Issue

## The Problem

When a parent tries to sign up with a child's email, the app says "email doesn't exist" even though the child is registered in Supabase.

## Possible Causes

1. **RLS Policy Blocking**: Row Level Security policies might be preventing unauthenticated users from checking child emails
2. **Case Sensitivity**: Email comparison might be case-sensitive
3. **Whitespace Issues**: Extra spaces in email

## Solutions

### Solution 1: Update RLS Policy (Recommended)

Run this SQL in Supabase SQL Editor:

```sql
-- Allow checking if child email exists (for parent signup)
CREATE POLICY "Allow child email existence check"
  ON users FOR SELECT
  USING (role = 'child');
```

This allows anyone (including unauthenticated parents during signup) to check if a child email exists.

### Solution 2: Verify Child Email in Supabase

1. Go to Supabase Dashboard → Table Editor → users
2. Find your child user
3. Check:
   - **Email field**: Copy the exact email (including case)
   - **Role field**: Should be exactly `child` (lowercase)
4. Use that exact email when signing up as parent

### Solution 3: Check for Common Issues

1. **Email Case**: The app now normalizes emails to lowercase, but verify in Supabase
2. **Extra Spaces**: Make sure there are no leading/trailing spaces
3. **Role Value**: In Supabase, check that role is exactly `child` (not `Child` or `CHILD`)

### Solution 4: Test Directly in Supabase

Run this query in SQL Editor to check if your child exists:

```sql
SELECT email, role, name 
FROM users 
WHERE role = 'child' 
AND LOWER(email) = LOWER('your-child-email@example.com');
```

Replace `'your-child-email@example.com'` with the actual child email.

## Quick Debug Steps

1. **Check Browser Console** (F12):
   - Look for error messages when checking child email
   - Check network requests to Supabase

2. **Check Supabase Logs**:
   - Go to Logs → Postgres Logs
   - Look for RLS policy violations

3. **Verify Child User**:
   - Email matches exactly (case-insensitive now)
   - Role is `child` (lowercase)
   - User is not disabled (`is_disabled = false`)

## After Fixing

1. Try signing up as parent again
2. Enter the child's email exactly as it appears in Supabase
3. The app should now find the child and show a green checkmark





