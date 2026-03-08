# 🧪 Testing Guide: Fluttermoji Avatar System

## ✅ Prerequisites

### Step 1: Run Database Migration

**Before testing, you MUST run the database migration:**

1. Open **Supabase Dashboard**
2. Go to **SQL Editor**
3. Click **New Query**
4. Copy and paste the contents of `add_fluttermoji_column.sql`
5. Click **Run** (or press Ctrl+Enter)

**Expected Result:**
```
✅ Fluttermoji data column added successfully!
📊 Users can now store emoji avatar customizations
```

---

## 🚀 Testing Steps

### Test 1: First-Time User Flow (New Account)

#### Setup:
1. **Create a new test account:**
   - Sign up with a new email
   - Complete registration
   - Login

#### Expected Flow:
1. ✅ Login completes successfully
2. ✅ **Gift Screen appears** (not dashboard)
3. ✅ Gift box shows with "Welcome to MuteMate!" message
4. ✅ Confetti animation plays when you tap gift
5. ✅ **Fluttermoji Customizer opens** automatically
6. ✅ Customizer shows:
   - Avatar preview at top
   - Customization options below (hair, eyes, skin, etc.)
   - "Save & Continue" button at bottom

#### Customize Avatar:
1. ✅ Try different hair styles
2. ✅ Change eye color/shape
3. ✅ Adjust skin tone
4. ✅ Modify mouth expression
5. ✅ Preview updates in real-time

#### Save Avatar:
1. ✅ Click "Save & Continue"
2. ✅ Loading indicator shows
3. ✅ Success message appears
4. ✅ **Dashboard opens** with your custom avatar
5. ✅ Avatar shows in top-right corner

---

### Test 2: Returning User Flow (Existing Account)

#### Setup:
1. **Login with existing account** (one that already created avatar)

#### Expected Flow:
1. ✅ Login completes successfully
2. ✅ **Dashboard opens directly** (no gift screen)
3. ✅ Your custom Fluttermoji avatar appears in:
   - Top-right corner (profile picture)
   - Drawer header (if applicable)
   - Any other avatar displays

---

### Test 3: Customize Existing Avatar

#### Steps:
1. Login with account that has avatar
2. On Dashboard, **tap the avatar** in top-right corner
   - OR
3. Open drawer (menu icon) → Tap "My Avatar"

#### Expected Flow:
1. ✅ **Avatar Customizer opens**
2. ✅ Your current avatar is loaded
3. ✅ All your previous customizations are visible
4. ✅ Make changes (hair, eyes, etc.)
5. ✅ Preview updates in real-time
6. ✅ Click checkmark (✓) in AppBar to save
7. ✅ Success message: "Avatar saved successfully! 🎉"
8. ✅ Navigate back to dashboard
9. ✅ Updated avatar shows everywhere

---

### Test 4: Dashboard Integration

#### Check Avatar Display:
1. ✅ Avatar shows in welcome section (top-right)
2. ✅ Avatar is circular with border
3. ✅ Avatar matches your customizations
4. ✅ Tap avatar → Opens customizer

#### Check Navigation:
1. ✅ Drawer → "My Avatar" → Opens customizer
2. ✅ Avatar tap → Opens customizer

---

### Test 5: Shop Screen Integration

#### Steps:
1. Navigate to Shop (from dashboard or menu)
2. Check avatar preview section

#### Expected:
1. ✅ Avatar preview shows your Fluttermoji avatar
2. ✅ Avatar displays correctly with customization
3. ✅ Avatar updates if you customize and return

---

### Test 6: Avatar Gallery Screen

#### Steps:
1. Open drawer → "My Avatar" (if still accessible)
   - OR navigate to `/avatar-gallery`

#### Expected:
1. ✅ Current avatar shows with "This is You!" badge
2. ✅ Fluttermoji avatar displays correctly
3. ✅ "Customize Avatar" button works
4. ✅ Tapping button opens customizer

---

## 🐛 Troubleshooting

### Issue: Gift Screen Doesn't Appear for New User

**Check:**
1. ✅ Did you run the database migration SQL?
2. ✅ Check browser console for errors
3. ✅ Verify user doesn't already have avatar data

**Fix:**
```sql
-- Check if user has Fluttermoji data
SELECT * FROM user_avatars WHERE user_id = 'your-user-id';

-- If data exists, delete it to test first-time flow
DELETE FROM user_avatars WHERE user_id = 'your-user-id';
```

---

### Issue: Avatar Not Saving

**Check:**
1. ✅ Browser console for errors (F12)
2. ✅ Database connection
3. ✅ User is logged in

**Debug:**
```dart
// Check console output
// Should see: "✅ Fluttermoji data saved successfully"
```

---

### Issue: Avatar Shows as Default (Not Customized)

**Check:**
1. ✅ Database has `fluttermoji_data` column
2. ✅ Data was saved successfully
3. ✅ Avatar service loads data correctly

**Debug:**
```sql
-- Check stored data
SELECT fluttermoji_data FROM user_avatars WHERE user_id = 'your-user-id';
-- Should show JSON object, not NULL
```

---

### Issue: Customizer Doesn't Load Existing Avatar

**Check:**
1. ✅ `_loadExistingAvatar()` runs in `initState`
2. ✅ Console shows "Error loading existing avatar" if fails
3. ✅ Fluttermoji controller is initialized

**Fix:**
- Check browser console for errors
- Verify Fluttermoji package is installed: `flutter pub get`

---

## 📱 Testing Checklist

### First-Time User:
- [ ] Gift screen appears after login
- [ ] Gift box animation works
- [ ] Confetti plays on tap
- [ ] Customizer opens automatically
- [ ] Can customize all features
- [ ] Preview updates in real-time
- [ ] Save button works
- [ ] Success message shows
- [ ] Dashboard opens with custom avatar
- [ ] Avatar displays correctly on dashboard

### Returning User:
- [ ] Dashboard opens directly (no gift)
- [ ] Custom avatar displays on dashboard
- [ ] Can tap avatar to customize
- [ ] Customizer loads existing avatar
- [ ] Changes save correctly
- [ ] Updated avatar appears everywhere

### Integration:
- [ ] Avatar shows in shop preview
- [ ] Avatar shows in gallery
- [ ] Navigation works correctly
- [ ] All screens updated

---

## 🔍 Quick Test Commands

### Check Database:
```sql
-- See all user avatars with Fluttermoji data
SELECT 
  user_id,
  avatar_id,
  CASE 
    WHEN fluttermoji_data IS NULL THEN 'No Fluttermoji data'
    ELSE 'Has Fluttermoji data'
  END as status
FROM user_avatars;
```

### Reset Test User:
```sql
-- Delete avatar to test first-time flow again
DELETE FROM user_avatars WHERE user_id = 'your-test-user-id';
```

---

## 🎯 Expected Console Output

### Successful First-Time Flow:
```
🎁 First-time user detected, navigating to gift screen
✅ Fluttermoji data saved successfully
```

### Successful Customization:
```
✅ Fluttermoji data saved successfully
```

### Errors to Watch For:
```
❌ Error saving Fluttermoji data: ...
❌ Error loading existing avatar: ...
```

---

## 📸 Visual Checks

### Gift Screen:
- ✅ Purple/colorful gift box
- ✅ "Welcome to MuteMate!" text
- ✅ "Tap to Claim!" button
- ✅ Smooth animations

### Customizer:
- ✅ Avatar preview at top (circular)
- ✅ Customization tabs below
- ✅ Color pickers
- ✅ Save button visible
- ✅ Smooth scrolling

### Dashboard:
- ✅ Circular avatar in top-right
- ✅ Avatar matches customizations
- ✅ Professional appearance
- ✅ Border/shadow effects

---

## 🚨 Common Issues & Fixes

### Issue: "fluttermoji_data column doesn't exist"

**Fix:** Run the database migration SQL script

### Issue: Package not found

**Fix:** Run `flutter pub get`

### Issue: Avatar shows as icon instead of emoji

**Fix:** Check if `fluttermojiData` is null - user needs to customize first

---

## ✅ Success Criteria

Your implementation is working correctly if:

1. ✅ First-time users see gift screen
2. ✅ Customizer opens and works
3. ✅ Avatar saves to database
4. ✅ Avatar displays on dashboard
5. ✅ Can customize existing avatar
6. ✅ Changes persist across sessions
7. ✅ All navigation works smoothly

---

## 🎉 You're Done Testing When:

- [x] First-time flow works end-to-end
- [x] Avatar customizes correctly
- [x] Avatar saves and loads
- [x] Dashboard shows custom avatar
- [x] Can re-customize anytime
- [x] No errors in console
- [x] All screens updated

**Happy Testing!** 🚀














