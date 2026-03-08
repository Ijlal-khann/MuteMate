# 🧪 Testing Guide: Fluttermoji Unlock System

## ✅ Prerequisites

### Step 1: Run Database Migrations

**Before testing, you MUST run these SQL scripts in Supabase:**

1. **Open Supabase Dashboard** → SQL Editor
2. **Run these scripts in order:**

   **a) Create Unlocks Table:**
   - Open file: `create_fluttermoji_unlocks.sql`
   - Copy entire contents
   - Paste into SQL Editor
   - Click **Run** (or press Ctrl+Enter)

   **Expected Result:**
   ```
   ✅ Fluttermoji unlocks table created successfully!
   📊 Users can now unlock customization options via shop
   ```

   **b) Seed Shop Items:**
   - Open file: `seed_fluttermoji_shop_items.sql`
   - Copy entire contents
   - Paste into SQL Editor
   - Click **Run**

   **Expected Result:**
   ```
   ✅ Fluttermoji unlock shop items seeded successfully!
   📦 Created 5 unlock items in Avatar Customization category
   ```

---

## 🚀 Testing Steps

### Test 1: First-Time User - Unlock Granting

#### Setup:
1. **Create a NEW test account** (or delete existing avatar data):
   ```sql
   -- In Supabase SQL Editor:
   -- Delete test user's avatar and unlocks
   DELETE FROM user_fluttermoji_unlocks WHERE user_id = 'your-user-id';
   DELETE FROM user_avatars WHERE user_id = 'your-user-id';
   ```

2. **Run the app:**
   ```bash
   flutter run -d chrome
   ```

#### Expected Flow:
1. ✅ Login with new account
2. ✅ **Gift screen appears** (not dashboard)
3. ✅ Tap gift box → Confetti → Customizer opens
4. ✅ Customize avatar → Click "Save & Continue"

#### Verify Unlocks Were Granted:
**In Supabase SQL Editor, run:**
```sql
SELECT 
  user_id,
  unlock_type,
  unlocked_at
FROM user_fluttermoji_unlocks
WHERE user_id = 'your-user-id'
ORDER BY unlocked_at;
```

**Expected Result:**
Should see **5 rows** with these unlock types:
- ✅ `hair`
- ✅ `eyes`
- ✅ `mouth`
- ✅ `accessories`
- ✅ `skin_tone`

**All unlocked_at timestamps should be recent!**

---

### Test 2: Shop - Unlock Items Display

#### Steps:
1. **Login** with an account that has an avatar
2. **Navigate to Shop** (from dashboard or menu)
3. **Look for "Avatar Customization" category**

#### Expected:
1. ✅ "Avatar Customization" category/tab exists
2. ✅ **5 unlock items** visible:
   - More Hair Styles (150 coins)
   - Eye Variety Pack (150 coins)
   - Expression Pack (100 coins)
   - Accessory Collection (200 coins)
   - Complete Style Bundle (500 coins or 75 gems)

3. ✅ Items show:
   - Name and description
   - Price in coins/gems
   - Purchase button

---

### Test 3: Purchase Unlock Item

#### Steps:
1. **Go to Shop** → "Avatar Customization" category
2. **Check your coins/gems** (should have enough)
3. **Purchase "More Hair Styles"** (150 coins)
4. **Watch for:**
   - Currency deduction
   - Purchase confirmation
   - Celebration (if implemented)

#### Verify Unlock Was Granted:
**In Supabase SQL Editor:**
```sql
SELECT 
  unlock_type,
  unlocked_at,
  purchased_item_id
FROM user_fluttermoji_unlocks
WHERE user_id = 'your-user-id'
  AND unlock_type = 'hair'
ORDER BY unlocked_at DESC
LIMIT 1;
```

**Expected Result:**
- ✅ Should see `hair` unlock
- ✅ `purchased_item_id` should NOT be null (contains shop item ID)
- ✅ `unlocked_at` should be recent

#### Verify Currency Deduction:
**Check user_rewards table:**
```sql
SELECT total_points, total_gems
FROM user_rewards
WHERE user_id = 'your-user-id';
```

**Expected:** Coins decreased by 150

---

### Test 4: Purchase Full Access Bundle

#### Steps:
1. **Go to Shop** → "Avatar Customization"
2. **Purchase "Complete Style Bundle"** (500 coins or 75 gems)
3. **Verify unlock**

#### Check Database:
```sql
SELECT unlock_type
FROM user_fluttermoji_unlocks
WHERE user_id = 'your-user-id'
ORDER BY unlock_type;
```

**Expected Result:**
Should see **6 unlock types**:
- ✅ `hair`
- ✅ `eyes`
- ✅ `mouth`
- ✅ `accessories`
- ✅ `skin_tone`
- ✅ `full_access` ← NEW!

---

### Test 5: Service Methods - Check Unlock Status

#### Test in Code (or via debugging):

1. **Check if category is unlocked:**
   ```dart
   final isUnlocked = await FluttermojiUnlockService.isCategoryUnlocked(
     userId,
     FluttermojiUnlockService.unlockTypeEyes
   );
   print('Eyes unlocked: $isUnlocked'); // Should be true after purchase
   ```

2. **Get all unlocked categories:**
   ```dart
   final unlocks = await FluttermojiUnlockService.getUnlockedCategories(userId);
   print('Unlocked categories: $unlocks');
   // Should show: [hair, eyes, mouth, accessories, skin_tone]
   ```

3. **Get unlock count:**
   ```dart
   final count = await FluttermojiUnlockService.getUnlockCount(userId);
   print('Total unlocks: $count'); // Should be 5 or more
   ```

---

### Test 6: First-Time User - Grant Unlocks

#### Setup:
1. **Delete all unlocks for test user:**
   ```sql
   DELETE FROM user_fluttermoji_unlocks WHERE user_id = 'your-user-id';
   DELETE FROM user_avatars WHERE user_id = 'your-user-id';
   ```

2. **Test granting:**
   ```dart
   // This should be called automatically when avatar is created
   await FluttermojiUnlockService.grantFirstTimeUnlocks(userId);
   ```

#### Verify:
```sql
SELECT COUNT(*) as unlock_count
FROM user_fluttermoji_unlocks
WHERE user_id = 'your-user-id';
```

**Expected:** `unlock_count = 5`

---

## 🐛 Troubleshooting

### Issue: Unlocks Not Granted on First Avatar Creation

**Check:**
1. ✅ Is `grantFirstTimeUnlocks()` being called?
   - Check `avatar_service.dart` - `saveFluttermojiData()` method
   - Should call `FluttermojiUnlockService.grantFirstTimeUnlocks(userId)`

2. ✅ Check browser console for errors
3. ✅ Verify database table exists:
   ```sql
   SELECT * FROM user_fluttermoji_unlocks LIMIT 1;
   ```

**Fix:**
- Ensure database migration was run
- Check console for errors
- Verify user ID is correct

---

### Issue: Shop Items Not Showing

**Check:**
1. ✅ Was `seed_fluttermoji_shop_items.sql` run?
2. ✅ Check if category exists:
   ```sql
   SELECT * FROM item_categories WHERE name = 'Avatar Customization';
   ```
3. ✅ Check if items exist:
   ```sql
   SELECT ai.*, ic.name as category_name
   FROM avatar_items ai
   JOIN item_categories ic ON ai.category_id = ic.id
   WHERE ic.name = 'Avatar Customization';
   ```

**Fix:**
- Re-run seed script
- Check category name matches exactly

---

### Issue: Purchase Not Granting Unlock

**Check:**
1. ✅ Was currency deducted? (Check `user_rewards` table)
2. ✅ Was unlock inserted? (Check `user_fluttermoji_unlocks` table)
3. ✅ Check console for errors during purchase

**Debug:**
```sql
-- Check if unlock was created
SELECT * FROM user_fluttermoji_unlocks
WHERE user_id = 'your-user-id'
  AND purchased_item_id IS NOT NULL
ORDER BY unlocked_at DESC;
```

**Fix:**
- Check `shop_service.dart` - `purchaseItem()` method
- Ensure `_grantFluttermojiUnlock()` is called
- Verify item icon starts with `unlock_`

---

### Issue: "Already Owned" When Purchasing

**Check:**
```sql
-- See if unlock already exists
SELECT * FROM user_fluttermoji_unlocks
WHERE user_id = 'your-user-id'
  AND unlock_type = 'hair';
```

**If exists:**
- User already has this unlock
- Purchase should still work but unlock won't duplicate
- Check if unlock was from first-time grant

---

## 📋 Testing Checklist

### Database Setup:
- [ ] Unlocks table created
- [ ] Shop items seeded
- [ ] Category exists in database
- [ ] Items have correct `item_icon` (starts with `unlock_`)

### First-Time User Flow:
- [ ] Login → Gift screen appears
- [ ] Create avatar
- [ ] 5 unlocks granted in database
- [ ] Unlocks are: hair, eyes, mouth, accessories, skin_tone

### Shop Display:
- [ ] "Avatar Customization" category visible
- [ ] 5 unlock items display
- [ ] Prices shown correctly
- [ ] Purchase buttons work

### Purchase Flow:
- [ ] Can purchase unlock item
- [ ] Currency deducted correctly
- [ ] Unlock granted in database
- [ ] `purchased_item_id` is set

### Service Methods:
- [ ] `isCategoryUnlocked()` returns correct status
- [ ] `getUnlockedCategories()` returns list
- [ ] `getUnlockCount()` returns count

### Full Access Bundle:
- [ ] Purchase unlocks all categories
- [ ] `full_access` unlock type added

---

## 🔍 Quick Test Queries

### Check User's Unlocks:
```sql
SELECT 
  uf.unlock_type,
  uf.unlocked_at,
  ai.name as purchased_item_name
FROM user_fluttermoji_unlocks uf
LEFT JOIN avatar_items ai ON uf.purchased_item_id = ai.id
WHERE uf.user_id = 'your-user-id'
ORDER BY uf.unlocked_at;
```

### Check Shop Items:
```sql
SELECT 
  ai.name,
  ai.price_coins,
  ai.price_gems,
  ai.item_icon,
  ic.name as category
FROM avatar_items ai
JOIN item_categories ic ON ai.category_id = ic.id
WHERE ic.name = 'Avatar Customization'
ORDER BY ai.display_order;
```

### Verify First-Time Grants:
```sql
-- Should show 5 unlocks with NULL purchased_item_id (free grants)
SELECT 
  unlock_type,
  CASE 
    WHEN purchased_item_id IS NULL THEN 'Free (First-Time)'
    ELSE 'Purchased'
  END as unlock_source
FROM user_fluttermoji_unlocks
WHERE user_id = 'your-user-id'
ORDER BY unlock_type;
```

---

## ✅ Success Criteria

Your unlock system is working correctly if:

1. ✅ First-time users get 5 unlocks automatically
2. ✅ Shop shows "Avatar Customization" category
3. ✅ Unlock items can be purchased
4. ✅ Purchases grant unlocks in database
5. ✅ Service methods return correct unlock status
6. ✅ Full access bundle unlocks all categories
7. ✅ No errors in console or database

---

## 🎉 You're Done Testing When:

- [x] All database migrations run successfully
- [x] First-time unlocks grant correctly
- [x] Shop items display properly
- [x] Purchases grant unlocks
- [x] Service methods work correctly
- [x] No errors or issues found

**Happy Testing!** 🚀














