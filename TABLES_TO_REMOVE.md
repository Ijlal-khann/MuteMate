# 🗑️ Tables to Remove: Clear Answer

## ✅ **KEEP ALL THESE TABLES** - Still Actively Used:

### Reward System (KEEP):
- ✅ badges
- ✅ certificates  
- ✅ milestones
- ✅ titles
- ✅ pending_rewards
- ✅ reward_transactions
- ✅ user_badges
- ✅ user_milestones
- ✅ user_rewards

### Fluttermoji System (KEEP):
- ✅ **avatars** - Still needed! (user_avatars.avatar_id references it)
- ✅ **user_avatars** - Stores Fluttermoji data + avatar_id
- ✅ **user_fluttermoji_unlocks** - Tracks unlock status

### Shop System (KEEP):
- ✅ **item_categories** - Shop categories (includes "Avatar Customization")
- ✅ **avatar_items** - Shop items (includes Fluttermoji unlock items!)
- ✅ **user_inventory** - Tracks purchased items

### Parent-Child System (KEEP):
- ✅ parent_child_links
- ✅ parent_with_children

---

## ❌ **ONLY 1 TABLE TO REMOVE:**

### **user_equipped_items** ✅ SAFE TO REMOVE

**Why:**
- Fluttermoji doesn't use equipment slots
- Old 2.5D avatar system used this for clothing
- Not referenced by Fluttermoji system

**Impact:** None - not used anymore

---

## 🔍 **CHECK FIRST (But Probably Keep):**

### **user_avatar_items** 
- **Status:** Might be duplicate of `user_inventory`
- **Check:** See if both are used or if one is legacy
- **Recommendation:** Check codebase first before removing

---

## 📋 **Safe Removal SQL:**

```sql
-- ✅ SAFE TO RUN - Only removes unused table
DROP TABLE IF EXISTS user_equipped_items CASCADE;
```

**That's it!** Only 1 table is safe to remove.

---

## ✅ **Summary:**

**Keep:** 18 tables ✅
**Remove:** 1 table (user_equipped_items) ❌
**Check First:** 1 table (user_avatar_items) 🔍

**Most tables are still needed because:**
- Reward system tables = Core functionality
- `avatars` table = Still referenced by `user_avatars.avatar_id`
- `avatar_items` = Contains your Fluttermoji unlock items!
- `user_inventory` = Tracks shop purchases (including unlocks)
- `item_categories` = Shop categories (including "Avatar Customization")

---

## 🎯 **Quick Answer:**

**Remove only:**
- ❌ `user_equipped_items`

**Keep everything else!** ✅














