# Supabase Integration Guide for Mutemate

## 📋 Prerequisites
- A Supabase account (sign up at https://supabase.com)
- Your Flutter project with Supabase dependencies installed

## 🚀 Step-by-Step Setup

### Step 1: Create a Supabase Project
1. Go to https://app.supabase.com
2. Click "New Project"
3. Fill in:
   - **Project Name**: Mutemate (or your preferred name)
   - **Database Password**: Create a strong password (save it!)
   - **Region**: Choose closest to your users
4. Click "Create new project" (takes 1-2 minutes)

### Step 2: Get Your API Keys
1. In your Supabase dashboard, go to **Settings** → **API**
2. Copy the following:
   - **Project URL** (e.g., `https://xxxxxxxxxxxxx.supabase.co`)
   - **anon/public key** (starts with `eyJhbGci...`)

### Step 3: Configure Your Flutter App
1. Open `lib/config/supabase_config.dart`
2. Replace the placeholder values:
   ```dart
   static const String supabaseUrl = 'YOUR_SUPABASE_URL';
   static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
   ```
3. Save the file

### Step 4: Set Up Database Schema
1. In Supabase dashboard, go to **SQL Editor**
2. Click "New Query"
3. Copy and paste the entire contents of `database_schema.sql`
4. Click "Run" (or press Ctrl+Enter)
5. You should see "Success. No rows returned"

### Step 5: Configure Authentication
1. Go to **Authentication** → **Settings**
2. Under "Site URL", set it to your app's URL (for web: `http://localhost:3000`)
3. Under "Redirect URLs", add:
   - `http://localhost:3000/**` (for development)
   - Your production URL when ready
4. **Email Auth** should be enabled by default
5. Optionally configure:
   - Email templates
   - Password requirements
   - Email confirmation (disable for testing, enable for production)

### Step 6: Test the Integration
1. Run your Flutter app: `flutter run -d chrome`
2. Try signing up a new user
3. Check **Authentication** → **Users** in Supabase dashboard
4. Check **Table Editor** → **users** to see the user profile

## 🔐 Security Notes

### Row Level Security (RLS)
The schema includes RLS policies that ensure:
- Users can only see/edit their own data
- Admins can see/edit all users
- Parents can see their linked children
- All policies are enforced at the database level

### API Keys
- **anon key**: Safe to use in client-side code (has RLS protection)
- **service_role key**: NEVER expose this in client code (bypasses RLS)

## 📊 Database Tables

### `users` Table
Stores user profiles with:
- `id`: UUID (linked to auth.users)
- `email`: User's email
- `name`: User's full name
- `role`: 'child', 'parent', or 'admin'
- `age`: Optional age field
- `child_email`: For parents linking to children
- `is_disabled`: Admin can disable accounts
- `preferences`: JSON field for user preferences
- `created_at`, `updated_at`: Timestamps

### `parent_child_links` Table
Links parents to their children:
- `parent_id`: UUID of parent user
- `child_id`: UUID of child user
- `created_at`: When link was created

## 🧪 Testing

### Test User Roles
1. **Create a Child User**:
   - Sign up with role 'child'
   - Should see child dashboard

2. **Create a Parent User**:
   - Sign up with role 'parent'
   - Enter child's email
   - Should see parent dashboard

3. **Create an Admin User**:
   - Sign up with role 'admin'
   - Or manually update a user's role in Supabase dashboard
   - Should see admin dashboard

### Test Authentication
- Sign up → Should create user in auth.users and users table
- Sign in → Should authenticate and load user profile
- Sign out → Should clear session
- Password reset → Should send email (check Supabase logs)

## 🐛 Troubleshooting

### "Invalid API key" error
- Check that you copied the correct keys
- Ensure no extra spaces in `supabase_config.dart`
- Restart your app after changing config

### "Row Level Security policy violation"
- Check that RLS policies are created (run schema SQL again)
- Verify user is authenticated
- Check user's role matches policy requirements

### User profile not created
- Check Supabase logs: **Logs** → **Postgres Logs**
- Verify trigger `on_auth_user_created` exists
- Manually create profile if needed

### Email not sending
- Check **Authentication** → **Settings** → **SMTP Settings**
- For development, emails go to Supabase logs
- Check **Authentication** → **Users** → Click user → **Email Logs**

## 📚 Next Steps

1. **Add more tables** for:
   - Lessons
   - Quizzes
   - Progress tracking
   - Rewards/badges
   - Games

2. **Implement real-time features**:
   - Live progress updates
   - Real-time notifications

3. **Add file storage**:
   - Upload lesson content
   - Store user avatars
   - 3D model files

4. **Set up production**:
   - Custom domain
   - Production database
   - Backup strategy
   - Monitoring

## 🔗 Useful Links

- [Supabase Flutter Docs](https://supabase.com/docs/reference/dart/introduction)
- [Supabase Auth Docs](https://supabase.com/docs/guides/auth)
- [Row Level Security Guide](https://supabase.com/docs/guides/auth/row-level-security)
- [Supabase Dashboard](https://app.supabase.com)

## 💡 Tips

- Use Supabase Studio (Table Editor) to manually inspect/edit data
- Enable email confirmation in production
- Set up database backups
- Monitor usage in dashboard
- Use Supabase CLI for local development (optional)





