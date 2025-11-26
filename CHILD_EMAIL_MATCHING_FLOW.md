# 🔍 How Child Email Matching Works

## Current Flow

### Step 1: Parent Types Child Email
```
Parent enters: "ijlalkhann6@gmail.com"
```

### Step 2: Debounced Check (1.5 seconds after typing stops)
```dart
// In sign_up_screen.dart - onChanged callback
Future.delayed(Duration(milliseconds: 1500), () {
  _checkChildEmail(value.trim());
});
```

### Step 3: Call Supabase Service
```dart
// In sign_up_screen.dart
final childExists = await SupabaseService.childEmailExists(email.trim());
```

### Step 4: Query Supabase Database
```dart
// In supabase_service.dart - getChildByEmail()
final children = await client
    .from('users')
    .select()
    .eq('role', 'child');
```

**This query:**
- Connects to Supabase
- Queries the `users` table
- Filters: `role = 'child'`
- Returns all children in the database

### Step 5: Match Email (Case-Insensitive)
```dart
// Loop through all children
for (var child in children) {
  final childEmailFromDb = child['email'].trim().toLowerCase();
  final parentInput = email.trim().toLowerCase();
  
  if (childEmailFromDb == parentInput) {
    return child; // ✅ Match found!
  }
}
```

### Step 6: Return Result
- **If found**: Show green checkmark ✅
- **If not found**: Show error message ❌

---

## The Problem: RLS Policy Blocking

**Current Issue:**
The query `SELECT * FROM users WHERE role = 'child'` is being **blocked by Row Level Security (RLS)** because:
- Parent is **not authenticated yet** (they're still signing up)
- RLS policies only allow authenticated users to read data
- No policy exists to allow unauthenticated users to check child emails

**Solution:**
Run this SQL in Supabase to allow the check:

```sql
CREATE POLICY "Allow child email existence check"
  ON users FOR SELECT
  USING (role = 'child');
```

This allows **anyone** (including unauthenticated parents) to check if a child email exists.

---

## Visual Flow Diagram

```
Parent Types Email
       ↓
[Wait 1.5 seconds]
       ↓
Check Email Format ✓
       ↓
Query Supabase: SELECT * FROM users WHERE role = 'child'
       ↓
[RLS Policy Check] ← ⚠️ BLOCKED if policy not set
       ↓
Get All Children from Database
       ↓
Loop Through Each Child:
  - Get child email from DB
  - Convert to lowercase: "ijlalkhann6@gmail.com"
  - Compare with parent input (also lowercase)
       ↓
Match Found? 
  ├─ YES → Show ✅ Green Checkmark
  └─ NO  → Show ❌ Error Message
```

---

## Code Locations

1. **User Input Handler**: `lib/screens/sign_up_screen.dart` (line 291-308)
2. **Validation Function**: `lib/screens/sign_up_screen.dart` (line 74-116)
3. **Supabase Query**: `lib/services/supabase_service.dart` (line 257-320)
4. **Email Existence Check**: `lib/services/supabase_service.dart` (line 302-312)

---

## Why It's Not Working

The query is being blocked by RLS. Check browser console (F12) - you'll see:
```
⚠️ Error fetching all children: PostgrestException: new row violates row-level security policy
```

**Fix:** Run the SQL policy fix in Supabase!





