# Individual Fluttermoji Item Unlock System

## Overview

Users can purchase **individual customization items** from the shop (not packs):
- Shop organized by Fluttermoji categories (Hair, Eyes, Mouth, Skin, Accessories, etc.)
- Each item is a specific style/option (e.g., "Curly Hair", "Big Eyes", "Happy Smile")
- Different prices for each item
- Users unlock specific options they purchase

---

## Implementation Plan

### Phase 1: Individual Shop Items

**1. Create Shop Items for Each Fluttermoji Option**

Instead of "packs", create individual items like:
- **Hair Category:**
  - "Curly Hair Style" - 50 coins
  - "Spiky Hair Style" - 75 coins
  - "Long Hair Style" - 100 coins
  - "Braided Hair Style" - 80 coins
  - etc.

- **Eyes Category:**
  - "Big Eyes Style" - 75 coins
  - "Round Eyes Style" - 60 coins
  - "Colorful Eyes" - 100 coins
  - etc.

- **Mouth Category:**
  - "Happy Smile" - 50 coins
  - "Big Grin" - 75 coins
  - "Cool Expression" - 60 coins
  - etc.

- **Accessories Category:**
  - "Cool Glasses" - 120 coins
  - "Stylish Hat" - 100 coins
  - "Fun Earrings" - 80 coins
  - etc.

**2. Update Database Schema**

- **File:** `create_individual_unlocks.sql`
- Modify `user_fluttermoji_unlocks` table to track individual items:
  - `unlock_type` → `item_name` (e.g., "curly_hair", "big_eyes")
  - `item_id` → Reference to shop item

**3. Update Unlock Service**

- Track individual items purchased
- Check if specific item is unlocked
- Grant unlock when item purchased

---

### Phase 2: Shop Organization

**4. Shop Screen by Category**

- **File:** `lib/screens/shop_screen.dart`
- Organize shop items by Fluttermoji categories
- Category tabs matching customizer bottom icons:
  - Hair
  - Hair Color
  - Eyes
  - Mouth
  - Skin Tone
  - Accessories (Glasses, Hats, etc.)

**5. Shop Item Cards**

- Show individual items per category
- Display:
  - Item name
  - Preview/icon
  - Price
  - Lock icon if not purchased
  - Checkmark if purchased

---

### Phase 3: Customizer Integration

**6. Show Locked Items in Customizer**

- **File:** `lib/screens/avatar_customizer_screen.dart`
- Add lock overlays on unpurchased options
- Tap locked item → Navigate to shop with that category selected
- Show "Purchase in Shop" dialog

**7. Track Purchased Items**

- When user selects an option, check if unlocked
- If locked, show "Purchase this style" prompt
- After purchase, option becomes available

---

## Database Structure

### Shop Items Table Structure:

```sql
-- Individual unlock items
INSERT INTO avatar_items (
  name,
  description,
  category_id,
  price_coins,
  item_icon,
  slot_type,  -- 'hair', 'eyes', 'mouth', 'accessory', etc.
  unlock_type -- 'curly_hair', 'big_eyes', etc.
) VALUES
  -- Hair Items
  ('Curly Hair', 'Bouncy curly hair!', cat_hair, 50, 'hair_curly', 'hair', 'curly_hair'),
  ('Spiky Hair', 'Cool spiky style!', cat_hair, 75, 'hair_spiky', 'hair', 'spiky_hair'),
  ('Long Hair', 'Flowing long hair!', cat_hair, 100, 'hair_long', 'hair', 'long_hair'),
  
  -- Eyes Items
  ('Big Eyes', 'Expressive big eyes!', cat_eyes, 75, 'eyes_big', 'eyes', 'big_eyes'),
  ('Round Eyes', 'Cute round eyes!', cat_eyes, 60, 'eyes_round', 'eyes', 'round_eyes'),
  
  -- etc.
```

### Unlock Tracking:

```sql
-- Track individual items
CREATE TABLE user_fluttermoji_item_unlocks (
  id UUID PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id),
  item_id UUID REFERENCES avatar_items(id), -- Shop item purchased
  unlock_type VARCHAR(100), -- 'curly_hair', 'big_eyes', etc.
  unlocked_at TIMESTAMP,
  UNIQUE(user_id, unlock_type)
);
```

---

## User Flow

### Shopping Experience:

1. Go to Shop
2. See category tabs (Hair, Eyes, Mouth, etc.)
3. Tap "Hair" category
4. See list of individual hair styles:
   - Curly Hair (50 coins) 🔒
   - Spiky Hair (75 coins) 🔒
   - Long Hair (100 coins) ✅ (already purchased)
5. Purchase "Curly Hair"
6. Item unlocks
7. Go to customizer → Curly Hair is now available

### Customizer Experience:

1. Open customizer
2. See all hair options
3. Locked options show 🔒 icon
4. Tap locked option → "Purchase this style?"
5. Navigate to shop → Category pre-selected
6. Purchase → Return to customizer → Option unlocked

---

## Files to Create/Modify

### Create:
1. `create_individual_unlocks.sql` - Modified unlock schema
2. `seed_individual_fluttermoji_items.sql` - Individual shop items

### Modify:
1. `lib/services/fluttermoji_unlock_service.dart` - Track individual items
2. `lib/screens/shop_screen.dart` - Category-based organization
3. `lib/screens/avatar_customizer_screen.dart` - Lock indicators
4. `lib/services/shop_service.dart` - Handle individual purchases

---

## Questions to Confirm:

1. **How many items per category?**
   - Hair: 5-10 items?
   - Eyes: 5-10 items?
   - Mouth: 5-10 items?
   - Accessories: 5-10 items?

2. **Pricing structure:**
   - Same price per category?
   - Or varying prices (e.g., simple styles cheaper, complex styles more expensive)?

3. **First-time unlocks:**
   - Still give 1 free item per category?
   - Or make users purchase everything?

---

Ready to implement individual item unlock system! 🚀














