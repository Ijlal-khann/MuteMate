# ✅ Admin Signup Verification

## How Admin Signup Works

When an admin signs up, their details are automatically saved to Supabase:

### 1. **Signup Process**
- Admin fills form: Name, Email, Password
- `AuthService.signUp()` is called with `role: 'admin'`
- Supabase auth creates the user account
- User metadata includes: `name`, `role: 'admin'`

### 2. **Database Trigger**
- Trigger `on_auth_user_created` fires automatically
- Function `handle_new_user()` creates profile in `users` table
- Profile includes: `id`, `email`, `name`, `role: 'admin'`

### 3. **Fallback (if trigger fails)**
- Code checks if profile exists after 500ms
- If missing, `createUserProfile()` manually creates it
- Ensures admin profile is always created

## Verify Admin is Saved

### Method 1: Check Supabase Dashboard
1. Go to **Supabase Dashboard** → **Table Editor** → **users**
2. Look for rows with `role = 'admin'`
3. ✅ You should see admin's email, name, and role

### Method 2: Check Authentication
1. Go to **Authentication** → **Users**
2. Find the admin's email
3. Check **User Metadata** - should show `role: 'admin'`

### Method 3: Run SQL Query
```sql
SELECT id, email, name, role, created_at
FROM users
WHERE role = 'admin'
ORDER BY created_at DESC;
```

## If Admin is NOT Saved

### Run This SQL Fix:
1. Go to **Supabase Dashboard** → **SQL Editor**
2. Copy and paste contents of `ensure_admin_signup_works.sql`
3. Click **Run**
4. This will:
   - Update the trigger function
   - Ensure trigger is enabled
   - Verify RLS policies

## Expected Result

After admin signup, you should see in `users` table:
- ✅ `id`: UUID (from auth.users)
- ✅ `email`: Admin's email
- ✅ `name`: Admin's name
- ✅ `role`: `'admin'`
- ✅ `created_at`: Timestamp

## Troubleshooting

### Admin profile not created?
1. Check browser console (F12) for errors
2. Check Supabase logs → Postgres Logs
3. Run `ensure_admin_signup_works.sql`
4. Verify trigger exists: Check `verify_admin_signup.sql`

### Admin can't see their profile?
1. Check RLS policies allow admins to view their own profile
2. Verify admin is authenticated
3. Check `getCurrentUserProfile()` returns data





