-- ============================================
-- REMOVE SHOP ITEMS WITHOUT MATCHING IMAGES
-- ============================================
-- This script removes items from avatar_items table
-- that don't have corresponding image files in assets/items/

-- List of item_icon values that HAVE images:
-- ✓ shirt_basic.jpeg
-- ✓ shirt_jacket.jpeg
-- ✓ pants_basic.jpeg
-- ✓ hat_cap.jpeg
-- ✓ glasses_shades.jpeg
-- ✓ shoes_sneakers.jpeg

-- Delete all items that DON'T have matching images
DELETE FROM avatar_items
WHERE item_icon NOT IN (
  'shirt_basic',      -- Has image: shirt_basic.jpeg
  'shirt_jacket',     -- Has image: shirt_jacket.jpeg
  'pants_basic',      -- Has image: pants_basic.jpeg
  'hat_cap',          -- Has image: hat_cap.jpeg
  'glasses_shades',   -- Has image: glasses_shades.jpeg
  'shoes_sneakers'    -- Has image: shoes_sneakers.jpeg
);

-- Verify what's left
SELECT 
  name, 
  item_icon, 
  slot_type,
  price_coins,
  price_gems,
  is_free
FROM avatar_items
ORDER BY slot_type, display_order;

-- Show count
SELECT 
  COUNT(*) as total_items_remaining,
  COUNT(*) FILTER (WHERE slot_type = 'shirt') as shirts,
  COUNT(*) FILTER (WHERE slot_type = 'pants') as pants,
  COUNT(*) FILTER (WHERE slot_type = 'hat') as hats,
  COUNT(*) FILTER (WHERE slot_type = 'glasses') as glasses,
  COUNT(*) FILTER (WHERE slot_type = 'shoes') as shoes,
  COUNT(*) FILTER (WHERE slot_type = 'accessory') as accessories
FROM avatar_items;

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Removed all items without matching images!';
  RAISE NOTICE '📦 Only items with actual image files remain in shop.';
END $$;














