-- ============================================
-- ADD USERNAME FIELD FOR CHILDREN
-- ============================================
-- This updates the database to support usernames for children
-- Children don't need emails, they use usernames instead

-- Add username column (unique, for children)
ALTER TABLE users ADD COLUMN IF NOT EXISTS username TEXT;

-- Create unique index on username (only for children)
-- Note: We'll enforce uniqueness in application logic or with a partial unique index
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_username_unique 
ON users(username) 
WHERE username IS NOT NULL AND role = 'child';

-- Make email optional for children (but still required for parents/admins)
-- We can't make it nullable directly if there are existing constraints,
-- but we'll handle this in the application logic

-- Update the child_email field to child_username for parents
ALTER TABLE users ADD COLUMN IF NOT EXISTS child_username TEXT;

-- Update the view to use username instead of email for children
DROP VIEW IF EXISTS parent_with_children;

CREATE VIEW parent_with_children AS
SELECT 
  p.id AS parent_id,
  p.email AS parent_email,
  p.name AS parent_name,
  p.role AS parent_role,
  p.created_at AS parent_created_at,
  -- Child information (using username instead of email)
  c.id AS child_id,
  c.username AS child_username,
  c.name AS child_name,
  c.age AS child_age,
  c.role AS child_role,
  c.created_at AS child_created_at,
  -- Link information
  pcl.created_at AS link_created_at
FROM users p
LEFT JOIN parent_child_links pcl ON p.id = pcl.parent_id
LEFT JOIN users c ON pcl.child_id = c.id
WHERE p.role = 'parent';

-- Update the trigger function to handle username
CREATE OR REPLACE FUNCTION update_parent_child_info()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE users
  SET 
    linked_child_id = NEW.child_id,
    linked_child_name = (SELECT name FROM users WHERE id = NEW.child_id),
    linked_child_username = (SELECT username FROM users WHERE id = NEW.child_id),
    updated_at = NOW()
  WHERE id = NEW.parent_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add linked_child_username column if it doesn't exist
ALTER TABLE users ADD COLUMN IF NOT EXISTS linked_child_username TEXT;

-- Update existing links to populate username
UPDATE users p
SET 
  linked_child_username = c.username,
  updated_at = NOW()
FROM parent_child_links pcl
JOIN users c ON pcl.child_id = c.id
WHERE p.id = pcl.parent_id
  AND p.role = 'parent'
  AND p.linked_child_username IS NULL;

-- Update RLS policy to allow checking child username (similar to email check)
DROP POLICY IF EXISTS "Allow child username existence check" ON users;
CREATE POLICY "Allow child username existence check"
  ON users FOR SELECT
  USING (role = 'child');

-- Grant access to the view
GRANT SELECT ON parent_with_children TO authenticated;
GRANT SELECT ON parent_with_children TO anon;





