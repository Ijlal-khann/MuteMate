-- ============================================
-- UPDATE DATABASE TRIGGER FOR USERNAME
-- ============================================
-- This updates the trigger function to handle username for children

-- Update the trigger function to include username
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, name, role, username, child_email, child_username)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', 'User'),
    COALESCE(NEW.raw_user_meta_data->>'role', 'child'),
    NEW.raw_user_meta_data->>'username',
    NEW.raw_user_meta_data->>'child_email',
    NEW.raw_user_meta_data->>'child_username'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;





