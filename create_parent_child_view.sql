-- ============================================
-- CREATE VIEW: PARENTS WITH CHILDREN
-- ============================================
-- This view shows parent information along with their linked children
-- Makes it easy to see in Supabase which parent has which child

-- Drop existing view if it exists
DROP VIEW IF EXISTS parent_with_children;

-- Create view that joins parents with their children
CREATE VIEW parent_with_children AS
SELECT 
  p.id AS parent_id,
  p.email AS parent_email,
  p.name AS parent_name,
  p.role AS parent_role,
  p.created_at AS parent_created_at,
  -- Child information
  c.id AS child_id,
  c.email AS child_email,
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

-- Grant access to authenticated users
GRANT SELECT ON parent_with_children TO authenticated;
GRANT SELECT ON parent_with_children TO anon;

-- ============================================
-- ADD CHILD_NAME FIELD TO USERS TABLE
-- ============================================
-- This adds a denormalized field so you can see child name directly in parent's record
-- Makes it easy to view in Supabase Table Editor

-- Add columns to store linked child info in parent's record
ALTER TABLE users ADD COLUMN IF NOT EXISTS linked_child_name TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS linked_child_id UUID REFERENCES users(id);

-- Create a function to update parent's child info when link is created
CREATE OR REPLACE FUNCTION update_parent_child_info()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE users
  SET 
    linked_child_id = NEW.child_id,
    linked_child_name = (SELECT name FROM users WHERE id = NEW.child_id),
    updated_at = NOW()
  WHERE id = NEW.parent_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger to auto-update parent's child info when link is created
DROP TRIGGER IF EXISTS on_parent_child_link_created ON parent_child_links;
CREATE TRIGGER on_parent_child_link_created
  AFTER INSERT ON parent_child_links
  FOR EACH ROW
  EXECUTE FUNCTION update_parent_child_info();

-- Update existing links (if any)
UPDATE users p
SET 
  linked_child_id = pcl.child_id,
  linked_child_name = c.name,
  updated_at = NOW()
FROM parent_child_links pcl
JOIN users c ON pcl.child_id = c.id
WHERE p.id = pcl.parent_id
  AND p.role = 'parent';

-- ============================================
-- FIX RLS FOR PARENT-CHILD LINKS (if not already done)
-- ============================================
DROP POLICY IF EXISTS "Parents can view own links" ON parent_child_links;
DROP POLICY IF EXISTS "Parents can create links" ON parent_child_links;

CREATE POLICY "Parents can view own links"
  ON parent_child_links FOR SELECT
  USING (parent_id = auth.uid());

CREATE POLICY "Parents can create links"
  ON parent_child_links FOR INSERT
  WITH CHECK (parent_id = auth.uid());

-- ============================================
-- VERIFY: Query to see parents with children
-- ============================================
-- Run this query to see all parents and their children:
-- SELECT * FROM parent_with_children ORDER BY parent_name;

