# 📊 Database Tables Analysis: What to Keep vs Remove

## ✅ KEEP - Still Being Used

### Reward System Tables (KEEP):
- ✅ **badges** - Badge definitions
- ✅ **certificates** - Certificate system
- ✅ **milestones** - Milestone definitions
- ✅ **titles** - Title definitions
- ✅ **pending_rewards** - Pending rewards queue
- ✅ **reward_transactions** - Reward transaction history
- ✅ **user_badges** - User's earned badges
- ✅ **user_milestones** - User milestone progress
- ✅ **user_rewards** - User's total points/gems/badges count

### Fluttermoji System Tables (KEEP):
- ✅ **user_avatars** - Stores Fluttermoji avatar data
- ✅ **user_fluttermoji_unlocks** - Tracks unlock status (NEW)

### Shop System Tables (KEEP - Still Used for Unlock Items):
- ✅ **item_categories** - Shop categories (includes "Avatar Customization")
- ✅ **avatar_items** - Shop items (includes Fluttermoji unlock items!)
- ✅ **user_inventory** - Tracks purchased items (includes unlock items)

### Parent-Child System (KEEP):
- ✅ **parent_child_links** - Links parents to children
- ✅ **parent_with_children** - View for parent dashboard

---

## ❓ UNCLEAR - Need to Check Usage

### Old Avatar System Tables (CHECK):

#### 1. **avatars** Table
- **Purpose:** Stores avatar character definitions (Default Hero, Urban Explorer, etc.)
- **Status:** ⚠️ **UNCLEAR** - Might still be referenced
- **Question:** Is this table still used for the Fluttermoji system?
- **Recommendation:** Check if `user_avatars.avatar_id` references this table

#### 2. **user_equipped_items** Table
- **Purpose:** Tracks equipped clothing items (shirts, pants, shoes, etc.)
- **Status:** ❌ **NOT NEEDED** - Old 2.5D system
- **Recommendation:** Can be removed (Fluttermoji doesn't use equipment)

#### 3. **user_avatar_items** Table
- **Purpose:** Tracks purchased avatar items (old system)
- **Status:** ❓ **CHECK** - Might be different from `user_inventory`
- **Recommendation:** Check if it's being used vs `user_inventory`

---

## ❌ REMOVE - Not Needed

### Old 2.5D Avatar Clothing System:

#### 1. **user_equipped_items** ✅ Safe to Remove
- **Why:** Fluttermoji doesn't use equipment slots
- **Impact:** None - not used with Fluttermoji

#### 2. Check: **user_avatar_items** (if duplicate of user_inventory)
- **Why:** If `user_inventory` serves the same purpose
- **Impact:** Low - if not referenced

---

## 🔍 Detailed Analysis

### Table: `avatars`
```sql
-- Check if still referenced
SELECT COUNT(*) 
FROM user_avatars 
WHERE avatar_id IS NOT NULL;
```
- **If referenced:** Keep it (user_avatars.avatar_id might still use it)
- **If not referenced:** Can be removed

### Table: `user_equipped_items`
- **Status:** ❌ **NOT NEEDED**
- **Reason:** Fluttermoji doesn't equip items like the old system
- **Safe to remove:** Yes

### Table: `avatar_items`
- **Status:** ✅ **KEEP - Still Used!**
- **Reason:** Contains Fluttermoji unlock items (unlock_hair, unlock_eyes, etc.)
- **Action:** Keep it!

### Table: `user_inventory`
- **Status:** ✅ **KEEP - Still Used!**
- **Reason:** Tracks purchased shop items (including unlock items)
- **Action:** Keep it!

---

## 📋 Recommended Actions

### Option 1: Conservative (Keep Everything)
**Action:** Keep all tables
**Reason:** Some might have historical data or future use

### Option 2: Clean (Remove Unused)
**Action:** Remove only clearly unused tables

**Tables to Remove:**
1. ❌ **user_equipped_items** - Not used with Fluttermoji

**Tables to Check First:**
1. 🔍 **avatars** - Check if `user_avatars.avatar_id` still references it
2. 🔍 **user_avatar_items** - Check if it's a duplicate of `user_inventory`

---

## 🛠️ Safe Removal Script

### Step 1: Check Dependencies
```sql
-- Check if avatars table is referenced
SELECT COUNT(*) as references_count
FROM user_avatars 
WHERE avatar_id IS NOT NULL;

-- Check if user_equipped_items has data
SELECT COUNT(*) as equipped_count
FROM user_equipped_items;

-- Check if user_avatar_items has data
SELECT COUNT(*) as avatar_items_count
FROM user_avatar_items;
```

### Step 2: Remove Unused Tables
```sql
-- Remove user_equipped_items (safe - not used)
DROP TABLE IF EXISTS user_equipped_items CASCADE;

-- Only remove if not referenced:
-- DROP TABLE IF EXISTS avatars CASCADE;  -- CHECK FIRST!
-- DROP TABLE IF EXISTS user_avatar_items CASCADE;  -- CHECK FIRST!
```

---

## ✅ Final Recommendation

### **DEFINITELY KEEP:**
1. All reward system tables (badges, milestones, etc.)
2. `user_avatars` (Fluttermoji data)
3. `user_fluttermoji_unlocks` (Unlock tracking)
4. `item_categories` (Shop categories)
5. `avatar_items` (Shop items - includes unlock items!)
6. `user_inventory` (Purchased items)

### **DEFINITELY REMOVE:**
1. ❌ `user_equipped_items` - Not used with Fluttermoji

### **CHECK BEFORE REMOVING:**
1. 🔍 `avatars` - Check if still referenced
2. 🔍 `user_avatar_items` - Check if duplicate of user_inventory

---

## 🎯 Quick Answer

**Most tables are still needed!** 

**Only table that's definitely safe to remove:**
- ❌ **user_equipped_items** (old clothing equipment system)

**Tables to check:**
- 🔍 **avatars** - Check references first
- 🔍 **user_avatar_items** - Check if duplicate

Everything else is actively used! ✅














