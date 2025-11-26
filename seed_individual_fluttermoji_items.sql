-- ============================================
-- SEED INDIVIDUAL FLUTTERMOJI CUSTOMIZATION ITEMS
-- ============================================
-- Individual shop items for each customization option
-- Organized by categories matching Fluttermoji customizer

DO $$
DECLARE
  cat_hair UUID;
  cat_eyes UUID;
  cat_mouth UUID;
  cat_skin UUID;
  cat_accessories UUID;
BEGIN
  -- Get or create categories
  SELECT id INTO cat_hair FROM item_categories WHERE name = 'Hair' OR name = 'Hair Styles';
  IF cat_hair IS NULL THEN
    INSERT INTO item_categories (name, icon_name, display_order)
    VALUES ('Hair', 'content_cut', 1)
    RETURNING id INTO cat_hair;
  END IF;

  SELECT id INTO cat_eyes FROM item_categories WHERE name = 'Eyes' OR name = 'Eye Styles';
  IF cat_eyes IS NULL THEN
    INSERT INTO item_categories (name, icon_name, display_order)
    VALUES ('Eyes', 'visibility', 2)
    RETURNING id INTO cat_eyes;
  END IF;

  SELECT id INTO cat_mouth FROM item_categories WHERE name = 'Mouth' OR name = 'Expressions';
  IF cat_mouth IS NULL THEN
    INSERT INTO item_categories (name, icon_name, display_order)
    VALUES ('Mouth', 'sentiment_satisfied', 3)
    RETURNING id INTO cat_mouth;
  END IF;

  SELECT id INTO cat_skin FROM item_categories WHERE name = 'Skin Tone' OR name = 'Skin';
  IF cat_skin IS NULL THEN
    INSERT INTO item_categories (name, icon_name, display_order)
    VALUES ('Skin Tone', 'palette', 4)
    RETURNING id INTO cat_skin;
  END IF;

  SELECT id INTO cat_accessories FROM item_categories WHERE name = 'Accessories';
  IF cat_accessories IS NULL THEN
    INSERT INTO item_categories (name, icon_name, display_order)
    VALUES ('Accessories', 'star', 5)
    RETURNING id INTO cat_accessories;
  END IF;

  -- ============================================
  -- HAIR STYLES (Individual Items)
  -- ============================================
  INSERT INTO avatar_items (
    name, description, category_id, price_coins, price_gems, is_free,
    item_icon, slot_type, display_order
  ) VALUES
    ('Short Hair', 'Neat short cut!', cat_hair, 0, 0, TRUE, 'hair_short', 'hair', 1),  -- FREE: First item
    ('Curly Hair', 'Bouncy curly hair style!', cat_hair, 50, 0, FALSE, 'hair_curly', 'hair', 2),
    ('Spiky Hair', 'Cool spiky style!', cat_hair, 75, 0, FALSE, 'hair_spiky', 'hair', 3),
    ('Long Hair', 'Flowing long hair!', cat_hair, 100, 0, FALSE, 'hair_long', 'hair', 4),
    ('Braided Hair', 'Beautiful braids!', cat_hair, 80, 0, FALSE, 'hair_braided', 'hair', 5),
    ('Ponytail', 'Fun ponytail style!', cat_hair, 60, 0, FALSE, 'hair_ponytail', 'hair', 6),
    ('Mohawk', 'Bold mohawk!', cat_hair, 90, 0, FALSE, 'hair_mohawk', 'hair', 7),
    ('Wavy Hair', 'Natural waves!', cat_hair, 70, 0, FALSE, 'hair_wavy', 'hair', 8)
  ON CONFLICT DO NOTHING;

  -- ============================================
  -- EYE STYLES (Individual Items)
  -- ============================================
  INSERT INTO avatar_items (
    name, description, category_id, price_coins, price_gems, is_free,
    item_icon, slot_type, display_order
  ) VALUES
    ('Round Eyes', 'Cute round eyes!', cat_eyes, 0, 0, TRUE, 'eyes_round', 'eyes', 1),  -- FREE: First item
    ('Big Eyes', 'Expressive big eyes!', cat_eyes, 75, 0, FALSE, 'eyes_big', 'eyes', 2),
    ('Almond Eyes', 'Elegant almond shape!', cat_eyes, 80, 0, FALSE, 'eyes_almond', 'eyes', 3),
    ('Colorful Eyes', 'Vibrant eye colors!', cat_eyes, 100, 0, FALSE, 'eyes_colorful', 'eyes', 4),
    ('Glowing Eyes', 'Mystical glowing eyes!', cat_eyes, 0, 25, FALSE, 'eyes_glowing', 'eyes', 5),
    ('Wink Eyes', 'Playful winking eyes!', cat_eyes, 65, 0, FALSE, 'eyes_wink', 'eyes', 6)
  ON CONFLICT DO NOTHING;

  -- ============================================
  -- MOUTH/EXPRESSION STYLES (Individual Items)
  -- ============================================
  INSERT INTO avatar_items (
    name, description, category_id, price_coins, price_gems, is_free,
    item_icon, slot_type, display_order
  ) VALUES
    ('Happy Smile', 'Big happy smile!', cat_mouth, 0, 0, TRUE, 'mouth_happy', 'mouth', 1),  -- FREE: First item
    ('Big Grin', 'Wide grin!', cat_mouth, 75, 0, FALSE, 'mouth_grin', 'mouth', 2),
    ('Cool Expression', 'Cool and confident!', cat_mouth, 60, 0, FALSE, 'mouth_cool', 'mouth', 3),
    ('Surprised', 'Surprised expression!', cat_mouth, 55, 0, FALSE, 'mouth_surprised', 'mouth', 4),
    ('Whistle', 'Whistling pose!', cat_mouth, 70, 0, FALSE, 'mouth_whistle', 'mouth', 5),
    ('Tongue Out', 'Playful tongue out!', cat_mouth, 65, 0, FALSE, 'mouth_tongue', 'mouth', 6)
  ON CONFLICT DO NOTHING;

  -- ============================================
  -- SKIN TONES (Individual Items)
  -- ============================================
  INSERT INTO avatar_items (
    name, description, category_id, price_coins, price_gems, is_free,
    item_icon, slot_type, display_order
  ) VALUES
    ('Light Tone', 'Light skin tone', cat_skin, 0, 0, TRUE, 'skin_light', 'skin_tone', 1),
    ('Medium Light', 'Medium-light skin tone', cat_skin, 30, 0, FALSE, 'skin_medium_light', 'skin_tone', 2),
    ('Medium', 'Medium skin tone', cat_skin, 40, 0, FALSE, 'skin_medium', 'skin_tone', 3),
    ('Medium Dark', 'Medium-dark skin tone', cat_skin, 50, 0, FALSE, 'skin_medium_dark', 'skin_tone', 4),
    ('Dark', 'Dark skin tone', cat_skin, 60, 0, FALSE, 'skin_dark', 'skin_tone', 5),
    ('Very Dark', 'Very dark skin tone', cat_skin, 70, 0, FALSE, 'skin_very_dark', 'skin_tone', 6)
  ON CONFLICT DO NOTHING;

  -- ============================================
  -- ACCESSORIES (Individual Items)
  -- ============================================
  INSERT INTO avatar_items (
    name, description, category_id, price_coins, price_gems, is_free,
    item_icon, slot_type, display_order
  ) VALUES
    ('No Accessory', 'No accessory', cat_accessories, 0, 0, TRUE, 'accessory_none', 'accessory', 1),  -- FREE: First item
    ('Cool Glasses', 'Stylish glasses!', cat_accessories, 120, 0, FALSE, 'accessory_glasses', 'accessory', 2),
    ('Sunglasses', 'Cool sunglasses!', cat_accessories, 150, 0, FALSE, 'accessory_sunglasses', 'accessory', 3),
    ('Beanie', 'Cozy beanie hat!', cat_accessories, 100, 0, FALSE, 'accessory_beanie', 'accessory', 4),
    ('Baseball Cap', 'Sporty cap!', cat_accessories, 90, 0, FALSE, 'accessory_cap', 'accessory', 5),
    ('Crown', 'Royal crown!', cat_accessories, 0, 40, FALSE, 'accessory_crown', 'accessory', 6),
    ('Earrings', 'Fun earrings!', cat_accessories, 80, 0, FALSE, 'accessory_earrings', 'accessory', 7),
    ('Necklace', 'Beautiful necklace!', cat_accessories, 110, 0, FALSE, 'accessory_necklace', 'accessory', 8),
    ('Mask', 'Cool face mask!', cat_accessories, 95, 0, FALSE, 'accessory_mask', 'accessory', 9)
  ON CONFLICT DO NOTHING;

  RAISE NOTICE '✅ Individual Fluttermoji items seeded successfully!';
  RAISE NOTICE '📦 Created: Hair (8), Eyes (6), Mouth (6), Skin (6), Accessories (8) = 34 items';
END $$;

