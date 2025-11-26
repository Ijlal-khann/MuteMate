# 👨‍👦 How to View Parent with Child in Supabase

## Quick Steps

### Option 1: View in `users` Table (Easiest)
1. Go to **Supabase Dashboard** → **Table Editor** → **users**
2. Find your parent (e.g., `Saif Khan`)
3. Look at these columns:
   - **linked_child_name**: Shows the child's name (e.g., "Ijlal Khan")
   - **linked_child_id**: Shows the child's UUID
4. ✅ **This is the easiest way!** The child name is right there in the parent's row.

### Option 2: Use the View (More Details)
1. Go to **Supabase Dashboard** → **Table Editor** → **parent_with_children** (view)
2. You'll see all parents with their linked children in one table
3. Columns include:
   - `parent_name`, `parent_email`
   - `child_name`, `child_email`, `child_age`
   - `link_created_at`

### Option 3: Query in SQL Editor
Run this query to see all parents with their children:

```sql
SELECT 
  p.name AS parent_name,
  p.email AS parent_email,
  p.linked_child_name AS child_name,
  c.email AS child_email,
  c.age AS child_age
FROM users p
LEFT JOIN users c ON p.linked_child_id = c.id
WHERE p.role = 'parent'
ORDER BY p.name;
```

---

## Setup Instructions

### Step 1: Run the SQL Script
1. Go to **Supabase Dashboard** → **SQL Editor** → **New Query**
2. Copy and paste the entire contents of `create_parent_child_view.sql`
3. Click **Run** (or press `Ctrl+Enter`)

This will:
- ✅ Add `linked_child_name` and `linked_child_id` fields to `users` table
- ✅ Create a trigger to auto-update these fields when links are created
- ✅ Create a view `parent_with_children` for detailed viewing
- ✅ Fix RLS policies for parent-child linking
- ✅ Update existing links (if any)

### Step 2: Test It
1. Sign up a new parent with a child email
2. Go to **Table Editor** → **users**
3. Find the parent and check the `linked_child_name` column
4. ✅ You should see the child's name!

---

## What Gets Updated Automatically

When a parent signs up with a child email:
1. ✅ Parent record is created in `users` table
2. ✅ Link is created in `parent_child_links` table
3. ✅ **Trigger automatically updates** `linked_child_name` and `linked_child_id` in parent's record
4. ✅ You can now see child name directly in parent's row!

---

## Troubleshooting

### If `linked_child_name` is NULL:
1. Check if link exists: Go to `parent_child_links` table
2. If link exists but name is NULL, run:
   ```sql
   UPDATE users p
   SET 
     linked_child_id = pcl.child_id,
     linked_child_name = c.name
   FROM parent_child_links pcl
   JOIN users c ON pcl.child_id = c.id
   WHERE p.id = pcl.parent_id
     AND p.role = 'parent'
     AND p.linked_child_name IS NULL;
   ```

### If view doesn't show data:
- Make sure you ran the entire SQL script
- Check that RLS policies allow viewing (they should by default)

---

## Summary

✅ **Easiest way**: Check `users` table → find parent → see `linked_child_name` column
✅ **More details**: Use `parent_with_children` view
✅ **Automatic**: Child name updates automatically when link is created





