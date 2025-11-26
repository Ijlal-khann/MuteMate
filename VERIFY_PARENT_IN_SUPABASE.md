# ✅ Verify Parent Entry in Supabase

## How to Check if Parent is Created

### Step 1: Check Authentication Users
1. Go to Supabase Dashboard → **Authentication** → **Users**
2. You should see your parent user with email: `Saifurrehman@gmail.com`
3. Status should be "Confirmed" or "Unconfirmed"

### Step 2: Check Users Table
1. Go to Supabase Dashboard → **Table Editor** → **users**
2. Look for a row with:
   - **email**: `Saifurrehman@gmail.com`
   - **name**: `Saif Khan`
   - **role**: `parent`
3. ✅ If you see this row, parent is successfully created!

### Step 3: Check Parent-Child Link (After Fix)
1. Go to **Table Editor** → **parent_child_links**
2. You should see a row linking:
   - **parent_id**: (parent's UUID)
   - **child_id**: (child's UUID - Ijlal Khan)
3. ⚠️ If this is missing, run the SQL fix below

---

## Fix Parent-Child Linking

The linking is failing because of RLS. Run this SQL:

```sql
-- Fix parent_child_links RLS
DROP POLICY IF EXISTS "Parents can view own links" ON parent_child_links;
DROP POLICY IF EXISTS "Parents can create links" ON parent_child_links;

CREATE POLICY "Parents can view own links"
  ON parent_child_links FOR SELECT
  USING (parent_id = auth.uid());

CREATE POLICY "Parents can create links"
  ON parent_child_links FOR INSERT
  WITH CHECK (parent_id = auth.uid());
```

After running this, the parent-child link will be created automatically during signup.

---

## Summary

✅ **Parent User**: Created in `auth.users` and `users` table
✅ **Child Email Check**: Working
⚠️ **Parent-Child Link**: Needs RLS fix (run SQL above)





