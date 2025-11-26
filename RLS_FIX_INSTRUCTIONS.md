# 🔧 Fix RLS Policy Error

## The Problem

You're getting this error:
```
PostgrestException(message: new row violates row-level security policy for table "users"
```

This happens because Row Level Security (RLS) policies are blocking the automatic user profile creation during signup.

## The Solution

Run this SQL in your Supabase SQL Editor to fix the RLS policies:

### Step 1: Open Supabase SQL Editor
1. Go to https://app.supabase.com
2. Select your project
3. Click **SQL Editor** (left sidebar)
4. Click **New Query**

### Step 2: Run the Fix
1. Open the file `fix_rls_policies.sql` from your project folder
2. **Copy ALL the SQL code** from that file
3. Paste it into the SQL Editor
4. Click **Run** (or press Ctrl+Enter)

### Step 3: Verify
After running, you should see "Success" message.

### Step 4: Test
1. Try signing up a new user again
2. The error should be gone!

## What This Fix Does

1. **Adds an INSERT policy** that allows user profiles to be created during signup
2. **Updates the trigger function** to handle conflicts better
3. **Keeps all security policies** for viewing/updating/deleting

## Alternative: Quick Fix (Less Secure)

If you want a quick temporary fix for testing only:

```sql
-- TEMPORARY: Disable RLS (NOT RECOMMENDED FOR PRODUCTION)
ALTER TABLE users DISABLE ROW LEVEL SECURITY;
```

**⚠️ WARNING**: This disables all security! Only use for testing, then re-enable:
```sql
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
```

## Still Having Issues?

1. Make sure you ran the **entire** `fix_rls_policies.sql` file
2. Check Supabase Logs → Postgres Logs for any errors
3. Verify the policies exist: Go to Table Editor → users → Click "Policies" tab





