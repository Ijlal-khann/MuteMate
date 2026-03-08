# Fix: Quiz Rewards "Unavailable" Issue

## Problem
When completing a quiz, the app shows **"Quiz completed! (Rewards unavailable)"** instead of awarding points.

## Root Cause
The database is **missing INSERT policies** for reward-related tables. The Row Level Security (RLS) is blocking the app from creating necessary reward records.

## Solution

### Step 1: Run the RLS Fix SQL
Go to your **Supabase Dashboard** → **SQL Editor** and run the `fix_reward_system_rls.sql` file:

```sql
-- This file adds missing INSERT policies for all reward tables
-- See: fix_reward_system_rls.sql
```

The fix adds INSERT policies for:
- ✅ `user_rewards` - For creating user reward records
- ✅ `reward_transactions` - For logging points earned
- ✅ `user_badges` - For awarding badges
- ✅ `user_milestones` - For tracking milestones
- ✅ `user_avatar_items` - For shop purchases
- ✅ `user_titles` - For title progression
- ✅ `certificates` - For achievement certificates

### Step 2: Ensure Badge & Milestone Seed Data Exists
Make sure you've run `seed_badges_milestones.sql` to create the initial badges and milestones.

To verify, run this query in Supabase SQL Editor:
```sql
-- Check if badges exist
SELECT COUNT(*) as badge_count FROM badges WHERE is_active = true;
-- Should return at least 10

-- Check if milestones exist
SELECT COUNT(*) as milestone_count FROM milestones WHERE is_active = true;
-- Should return at least 6

-- Check for quiz-related badges
SELECT name, condition_type, condition_value 
FROM badges 
WHERE condition_type IN ('complete_quizzes', 'quiz_count', 'perfect_quiz');
-- Should show "First Steps", "Quiz Enthusiast", etc.
```

### Step 3: Test the Fix

1. **Restart your app** (important to clear any cached errors)
2. **Complete a quiz** (use the dummy quiz for testing)
3. You should see:
   - ✅ **Celebration animation** with points earned
   - ✅ **Points added** to your total in the dashboard
   - ✅ **Badge notification** if you earned "First Steps" badge (for first quiz)

### Step 4: Verify Rewards Are Working

Check your rewards dashboard:
```dart
// Points should be visible
// Badges should appear in notifications (bell icon)
// You should be able to claim badges from notifications
```

## What Was Wrong?

The reward system works in this sequence:

1. **Quiz completes** → Calls `RewardService.awardPoints()`
2. **awardPoints()** tries to:
   - ❌ INSERT into `user_rewards` → **BLOCKED by RLS**
   - ❌ INSERT into `reward_transactions` → **BLOCKED by RLS**
3. **Error occurs** → Shows "Rewards unavailable"

After the fix:
1. **Quiz completes** → Calls `RewardService.awardPoints()`
2. **awardPoints()** successfully:
   - ✅ INSERT into `user_rewards` → **ALLOWED**
   - ✅ INSERT into `reward_transactions` → **ALLOWED**
3. **Badge check** → Creates pending rewards
4. **Success!** → Shows celebration and points

## Troubleshooting

### Still seeing "Rewards unavailable"?

1. **Check if SQL ran successfully**:
   ```sql
   -- Verify policies exist
   SELECT tablename, policyname, cmd
   FROM pg_policies 
   WHERE tablename IN ('user_rewards', 'reward_transactions')
     AND cmd = 'INSERT';
   ```
   You should see INSERT policies for both tables.

2. **Check Flutter console logs**:
   ```
   Look for error messages starting with:
   - "Error awarding points:"
   - "Error creating pending rewards:"
   - "Error in quiz completion:"
   ```

3. **Verify user_rewards record exists**:
   ```sql
   SELECT * FROM user_rewards WHERE user_id = 'YOUR_USER_ID';
   ```
   If it doesn't exist, the trigger might not be working.

4. **Manually create user_rewards** (if needed):
   ```sql
   INSERT INTO user_rewards (user_id, total_points, total_gems, total_badges, current_title_id)
   SELECT 
     'YOUR_USER_ID',
     0,
     0,
     0,
     (SELECT id FROM titles WHERE points_required = 0 LIMIT 1)
   ON CONFLICT (user_id) DO NOTHING;
   ```

### Check the Console for Specific Errors

When you complete a quiz, open the Flutter console/terminal and look for:
- ✅ `✅ Quiz points awarded: X` - Points were successfully added
- ✅ `🎖️ Checking badge eligibility...` - Badge system is running
- ✅ `🏆 Checking milestone eligibility...` - Milestone system is running
- ❌ `Error awarding points: ...` - Something failed in awardPoints
- ❌ `Error creating pending rewards: ...` - Badge/milestone check failed

## Files to Run in Supabase

Run these SQL files in order:

1. ✅ `database_schema.sql` - Core user tables
2. ✅ `rewards_schema.sql` - Reward system tables
3. ✅ `pending_rewards_schema.sql` - Pending rewards table
4. ✅ `seed_badges_milestones.sql` - Initial badges/milestones
5. ✅ **`fix_reward_system_rls.sql`** ← **Run this now!**

## Success Indicators

After the fix, you should see:
- 🎉 Quiz completion celebration with points
- 📊 Points reflected in dashboard
- 🔔 Badge notification after first quiz
- 🏆 Milestone progress tracking

---

**Need More Help?**
Check the Flutter console logs when completing a quiz and share the error messages if issues persist.







