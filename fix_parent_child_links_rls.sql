-- ============================================
-- FIX RLS POLICY FOR PARENT-CHILD LINKS
-- ============================================
-- This allows parents to link to their children after signup

-- Drop existing policies
DROP POLICY IF EXISTS "Parents can view own links" ON parent_child_links;
DROP POLICY IF EXISTS "Parents can create links" ON parent_child_links;

-- Allow parents to view their own links
CREATE POLICY "Parents can view own links"
  ON parent_child_links FOR SELECT
  USING (parent_id = auth.uid());

-- Allow parents to create links to children
-- This works for authenticated parents linking to their children
CREATE POLICY "Parents can create links"
  ON parent_child_links FOR INSERT
  WITH CHECK (parent_id = auth.uid());

-- Verify policies
SELECT 
  schemaname,
  tablename,
  policyname,
  cmd
FROM pg_policies 
WHERE tablename = 'parent_child_links'
ORDER BY policyname;





