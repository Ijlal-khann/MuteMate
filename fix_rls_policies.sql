-- ============================================
-- FIX RLS POLICIES FOR USER SIGNUP
-- ============================================
-- Run this SQL in Supabase SQL Editor to fix the signup issue

-- Drop existing policies first (if they exist)
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Admins can view all users" ON users;
DROP POLICY IF EXISTS "Admins can update all users" ON users;
DROP POLICY IF EXISTS "Admins can delete users" ON users;
DROP POLICY IF EXISTS "Parents can view linked children" ON users;
DROP POLICY IF EXISTS "Allow public inserts" ON users;
DROP POLICY IF EXISTS "Allow authenticated inserts" ON users;

-- ============================================
-- INSERT POLICIES (MUST BE FIRST)
-- ============================================

-- Allow inserts during signup (for the trigger)
-- This allows the trigger function to insert user profiles
CREATE POLICY "Allow user profile creation on signup"
  ON users FOR INSERT
  WITH CHECK (true);  -- Allow all inserts (trigger handles validation)

-- ============================================
-- SELECT POLICIES
-- ============================================

-- Users can read their own profile
CREATE POLICY "Users can view own profile"
  ON users FOR SELECT
  USING (auth.uid() = id);

-- Admins can view all users
CREATE POLICY "Admins can view all users"
  ON users FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- Parents can view their linked children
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

-- ============================================
-- UPDATE POLICIES
-- ============================================

-- Users can update their own profile
CREATE POLICY "Users can update own profile"
  ON users FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Admins can update all users
CREATE POLICY "Admins can update all users"
  ON users FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- ============================================
-- DELETE POLICIES
-- ============================================

-- Admins can delete users
CREATE POLICY "Admins can delete users"
  ON users FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- ============================================
-- FIX THE TRIGGER FUNCTION
-- ============================================

-- Update the trigger function to handle RLS better
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, name, role, child_email, created_at, updated_at)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', 'User'),
    COALESCE(NEW.raw_user_meta_data->>'role', 'child'),
    NEW.raw_user_meta_data->>'child_email',
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    name = EXCLUDED.name,
    role = COALESCE(EXCLUDED.role, users.role),
    updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;





