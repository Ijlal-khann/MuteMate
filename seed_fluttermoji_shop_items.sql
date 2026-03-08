-- ============================================
-- SEED FLUTTERMOJI UNLOCK SHOP ITEMS
-- ============================================
-- Shop items that unlock additional Fluttermoji customization options

DO $$
DECLARE
  cat_unlocks UUID;
BEGIN
  -- Get or create "Avatar Customization" category
  SELECT id INTO cat_unlocks FROM item_categories WHERE name = 'Avatar Customization';
  
  IF cat_unlocks IS NULL THEN
    INSERT INTO item_categories (name, icon_name, display_order)
    VALUES ('Avatar Customization', 'star', 1)
    RETURNING id INTO cat_unlocks;
  END IF;

  -- ============================================
  -- FLUTTERMOJI UNLOCK ITEMS
  -- ============================================
  -- These items unlock additional options within each customization category

  INSERT INTO avatar_items (
    name,
    description,
    category_id,
    price_coins,
    price_gems,
    is_free,
    item_icon,
    slot_type,
    display_order
  ) VALUES
    -- More Hair Styles - Unlocks additional hair options
    (
      'More Hair Styles',
      'Unlock 5+ more awesome hair styles!',
      cat_unlocks,
      150,
      0,
      FALSE,
      'unlock_hair',
      'hair',
      1
    ),
    -- Eye Variety Pack - Unlocks additional eye options
    (
      'Eye Variety Pack',
      'Get 5+ more cool eye styles!',
      cat_unlocks,
      150,
      0,
      FALSE,
      'unlock_eyes',
      'eyes',
      2
    ),
    -- Expression Pack - Unlocks additional mouth options
    (
      'Expression Pack',
      'Unlock 5+ more fun expressions!',
      cat_unlocks,
      100,
      0,
      FALSE,
      'unlock_mouth',
      'mouth',
      3
    ),
    -- Accessory Collection - Unlocks additional accessories
    (
      'Accessory Collection',
      'Unlock 5+ more cool accessories!',
      cat_unlocks,
      200,
      0,
      FALSE,
      'unlock_accessories',
      'accessory',
      4
    ),
    -- Complete Style Bundle - Unlocks ALL options
    (
      'Complete Style Bundle',
      'Unlock EVERYTHING! All customization options unlocked!',
      cat_unlocks,
      500,
      75,
      FALSE,
      'unlock_all',
      'accessory',
      5
    )
  ON CONFLICT DO NOTHING;

  RAISE NOTICE '✅ Fluttermoji unlock shop items seeded successfully!';
  RAISE NOTICE '📦 Created 5 unlock items in Avatar Customization category';
END $$;














