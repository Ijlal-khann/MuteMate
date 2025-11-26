# 🔧 Troubleshooting Sign-Up Errors

## Common Sign-Up Errors and Solutions

### Error: "An error occurred. Please try again."

This generic error means something went wrong. Check the following:

#### 1. **Database Schema Not Set Up**
**Problem**: The `users` table doesn't exist.

**Solution**:
- Go to Supabase Dashboard → SQL Editor
- Run the entire `database_schema.sql` file
- Verify tables exist: Go to Table Editor → You should see `users` and `parent_child_links`

#### 2. **Row Level Security (RLS) Blocking**
**Problem**: RLS policies are preventing user creation.

**Solution**:
- Go to Supabase Dashboard → Authentication → Policies
- Make sure RLS policies from `database_schema.sql` are created
- Temporarily disable RLS for testing:
  ```sql
  ALTER TABLE users DISABLE ROW LEVEL SECURITY;
  ```
  (Re-enable after testing!)

#### 3. **Trigger Not Working**
**Problem**: The automatic profile creation trigger isn't working.

**Solution**:
- Check if trigger exists:
  ```sql
  SELECT * FROM pg_trigger WHERE tgname = 'on_auth_user_created';
  ```
- If missing, re-run the trigger creation part of `database_schema.sql`

#### 4. **Email Already Exists**
**Problem**: Trying to sign up with an email that's already registered.

**Solution**: 
- Use a different email, or
- Sign in instead of signing up

#### 5. **Password Too Short**
**Problem**: Password must be at least 6 characters.

**Solution**: Use a password with 6+ characters.

### How to Debug

1. **Check Browser Console** (F12 → Console):
   - Look for error messages
   - Check network requests to Supabase

2. **Check Supabase Logs**:
   - Go to Supabase Dashboard → Logs → Postgres Logs
   - Look for error messages when you try to sign up

3. **Check Authentication Users**:
   - Go to Supabase Dashboard → Authentication → Users
   - See if user was created in auth but not in users table

4. **Test Database Directly**:
   ```sql
   -- Check if users table exists
   SELECT * FROM users LIMIT 1;
   
   -- Check if you can insert manually
   INSERT INTO users (id, email, name, role) 
   VALUES (gen_random_uuid(), 'test@test.com', 'Test User', 'child');
   ```

### Quick Fixes

#### Fix 1: Re-run Database Schema
```sql
-- Drop and recreate (CAREFUL - deletes all data!)
DROP TABLE IF EXISTS parent_child_links CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- Then run the full database_schema.sql again
```

#### Fix 2: Check RLS Policies
```sql
-- List all policies
SELECT * FROM pg_policies WHERE tablename = 'users';

-- If policies are missing, re-run the RLS section of database_schema.sql
```

#### Fix 3: Manual User Creation (for testing)
If sign-up fails, you can manually create a user in Supabase:
1. Go to Authentication → Users → Add User
2. Create user with email/password
3. Go to Table Editor → users
4. Manually add the profile row

### Still Having Issues?

1. **Check Supabase Project Status**: Make sure your project is active
2. **Check API Keys**: Verify credentials in `lib/config/supabase_config.dart`
3. **Check Network**: Make sure you can reach Supabase (no firewall blocking)
4. **Check Browser Console**: Look for CORS errors or network failures

### Getting More Detailed Errors

The app now prints errors to the console. To see them:
1. Open browser DevTools (F12)
2. Go to Console tab
3. Try signing up again
4. Look for error messages starting with "Sign up error:" or "Warning:"





