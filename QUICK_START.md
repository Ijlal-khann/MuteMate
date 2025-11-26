# 🚀 Quick Start Guide - Supabase Setup

## ✅ Step 1: Run Database Schema (5 minutes)

1. Open https://app.supabase.com
2. Select your project
3. Go to **SQL Editor** (left sidebar)
4. Click **New Query**
5. Open `database_schema.sql` from your project folder
6. **Copy ALL the SQL code** and paste it into the editor
7. Click **Run** (or press Ctrl+Enter)
8. ✅ You should see "Success. No rows returned"

## ✅ Step 2: Configure Authentication (2 minutes)

1. In Supabase, go to **Authentication** → **Settings**
2. Set **Site URL**: `http://localhost:3000`
3. Add to **Redirect URLs**:
   - `http://localhost:3000`
   - `http://localhost:3000/**`
4. **Disable** "Enable email confirmations" (for testing)
5. Click **Save**

## ✅ Step 3: Verify Setup (1 minute)

1. Go to **Table Editor** (left sidebar)
2. You should see 2 tables:
   - ✅ `users`
   - ✅ `parent_child_links`

## ✅ Step 4: Test Your App

1. Run: `flutter run -d chrome`
2. Sign up a new user
3. Check **Authentication** → **Users** in Supabase
4. Check **Table Editor** → **users**

## 🎉 You're Done!

Your app is now connected to Supabase!

---

## 📝 Your Credentials (Already Configured)

- **URL**: `https://ndxkdadwbmqrmjspbtch.supabase.co`
- **Anon Key**: Already in `lib/config/supabase_config.dart`

## 🆘 Need Help?

- Check `SUPABASE_SETUP_GUIDE.md` for detailed instructions
- Check Supabase **Logs** → **Postgres Logs** for errors
- Verify all SQL ran successfully





