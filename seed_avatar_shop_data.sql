-- ============================================
-- SEED DATA FOR AVATAR & SHOP SYSTEM
-- ============================================

-- ============================================
-- 1. SEED AVATARS (8 Characters)
-- ============================================
INSERT INTO avatars (name, description, price_coins, price_gems, is_free, avatar_icon, display_order) VALUES
  ('Default Hero', 'Your friendly starting character! Perfect for beginners.', 0, 0, TRUE, 'avatar_hero', 1),
  ('Urban Explorer', 'A cool city kid ready for adventure!', 500, 0, FALSE, 'avatar_explorer', 2),
  ('Tech Specialist', 'Loves gadgets and learning new things!', 0, 50, FALSE, 'avatar_tech', 3),
  ('Adventure Seeker', 'Always ready for outdoor fun!', 750, 0, FALSE, 'avatar_adventurer', 4),
  ('Creative Artist', 'Expresses through colors and creativity!', 0, 75, FALSE, 'avatar_artist', 5),
  ('Science Whiz', 'Curious about how the world works!', 1000, 0, FALSE, 'avatar_scientist', 6),
  ('Sports Star', 'Active and loves to play!', 0, 100, FALSE, 'avatar_sports', 7),
  ('Music Lover', 'Dances to the rhythm of sign language!', 0, 125, FALSE, 'avatar_music', 8)
ON CONFLICT DO NOTHING;

-- ============================================
-- 2. SEED ITEM CATEGORIES
-- ============================================
INSERT INTO item_categories (name, icon_name, display_order) VALUES
  ('All Items', 'apps', 0),
  ('Tops', 'checkroom', 1),
  ('Bottoms', 'sports_martial_arts', 2),
  ('Hats', 'emoji_objects', 3),
  ('Glasses', 'visibility', 4),
  ('Shoes', 'sports_tennis', 5),
  ('Accessories', 'star', 6)
ON CONFLICT (name) DO NOTHING;

-- Get category IDs for reference
DO $$
DECLARE
  cat_tops UUID;
  cat_bottoms UUID;
  cat_hats UUID;
  cat_glasses UUID;
  cat_shoes UUID;
  cat_accessories UUID;
BEGIN
  SELECT id INTO cat_tops FROM item_categories WHERE name = 'Tops';
  SELECT id INTO cat_bottoms FROM item_categories WHERE name = 'Bottoms';
  SELECT id INTO cat_hats FROM item_categories WHERE name = 'Hats';
  SELECT id INTO cat_glasses FROM item_categories WHERE name = 'Glasses';
  SELECT id INTO cat_shoes FROM item_categories WHERE name = 'Shoes';
  SELECT id INTO cat_accessories FROM item_categories WHERE name = 'Accessories';

  -- ============================================
  -- 3. SEED SHOP ITEMS - TOPS
  -- ============================================
  INSERT INTO avatar_items (name, description, category_id, price_coins, price_gems, is_free, item_icon, slot_type, display_order) VALUES
    ('Basic Tee', 'Simple and comfy!', cat_tops, 0, 0, TRUE, 'shirt_basic', 'shirt', 1),
    ('Cool Jacket', 'Stay stylish and warm!', cat_tops, 150, 0, FALSE, 'shirt_jacket', 'shirt', 2),
    ('Sport Jersey', 'Ready for action!', cat_tops, 200, 0, FALSE, 'shirt_jersey', 'shirt', 3),
    ('Fancy Dress', 'Perfect for special occasions!', cat_tops, 250, 0, FALSE, 'shirt_dress', 'shirt', 4),
    ('Superhero Cape', 'Be a hero!', cat_tops, 0, 30, FALSE, 'shirt_cape', 'shirt', 5),
    ('Rainbow Hoodie', 'Colorful and cozy!', cat_tops, 300, 0, FALSE, 'shirt_hoodie', 'shirt', 6),
    ('Star Sweater', 'Shine bright!', cat_tops, 180, 0, FALSE, 'shirt_sweater', 'shirt', 7),
    ('Beach Shirt', 'Ready for summer fun!', cat_tops, 120, 0, FALSE, 'shirt_beach', 'shirt', 8);

  -- ============================================
  -- 4. SEED SHOP ITEMS - BOTTOMS
  -- ============================================
  INSERT INTO avatar_items (name, description, category_id, price_coins, price_gems, is_free, item_icon, slot_type, display_order) VALUES
    ('Basic Pants', 'Comfortable everyday wear!', cat_bottoms, 0, 0, TRUE, 'pants_basic', 'pants', 1),
    ('Denim Jeans', 'Classic and cool!', cat_bottoms, 150, 0, FALSE, 'pants_jeans', 'pants', 2),
    ('Sport Shorts', 'Perfect for playing!', cat_bottoms, 100, 0, FALSE, 'pants_shorts', 'pants', 3),
    ('Fancy Skirt', 'Twirl and spin!', cat_bottoms, 200, 0, FALSE, 'pants_skirt', 'pants', 4),
    ('Rainbow Leggings', 'Bright and stretchy!', cat_bottoms, 180, 0, FALSE, 'pants_leggings', 'pants', 5),
    ('Cargo Pants', 'Lots of pockets!', cat_bottoms, 220, 0, FALSE, 'pants_cargo', 'pants', 6);

  -- ============================================
  -- 5. SEED SHOP ITEMS - HATS
  -- ============================================
  INSERT INTO avatar_items (name, description, category_id, price_coins, price_gems, is_free, item_icon, slot_type, display_order) VALUES
    ('Baseball Cap', 'Classic sporty style!', cat_hats, 100, 0, FALSE, 'hat_cap', 'hat', 1),
    ('Cozy Beanie', 'Keep warm and look cool!', cat_hats, 120, 0, FALSE, 'hat_beanie', 'hat', 2),
    ('Sun Hat', 'Perfect for sunny days!', cat_hats, 150, 0, FALSE, 'hat_sun', 'hat', 3),
    ('Party Hat', 'Celebrate every day!', cat_hats, 80, 0, FALSE, 'hat_party', 'hat', 4),
    ('Crown', 'Feel like royalty!', cat_hats, 0, 40, FALSE, 'hat_crown', 'hat', 5),
    ('Wizard Hat', 'Magical and mysterious!', cat_hats, 0, 35, FALSE, 'hat_wizard', 'hat', 6);

  -- ============================================
  -- 6. SEED SHOP ITEMS - GLASSES
  -- ============================================
  INSERT INTO avatar_items (name, description, category_id, price_coins, price_gems, is_free, item_icon, slot_type, display_order) VALUES
    ('Round Glasses', 'Smart and stylish!', cat_glasses, 80, 0, FALSE, 'glasses_round', 'glasses', 1),
    ('Cool Shades', 'Too cool for school!', cat_glasses, 100, 0, FALSE, 'glasses_shades', 'glasses', 2),
    ('Star Glasses', 'See the world sparkle!', cat_glasses, 120, 0, FALSE, 'glasses_star', 'glasses', 3),
    ('Heart Glasses', 'Love what you see!', cat_glasses, 0, 25, FALSE, 'glasses_heart', 'glasses', 4);

  -- ============================================
  -- 7. SEED SHOP ITEMS - SHOES
  -- ============================================
  INSERT INTO avatar_items (name, description, category_id, price_coins, price_gems, is_free, item_icon, slot_type, display_order) VALUES
    ('Sneakers', 'Comfortable for everyday!', cat_shoes, 0, 0, TRUE, 'shoes_sneakers', 'shoes', 1),
    ('Running Shoes', 'Built for speed!', cat_shoes, 150, 0, FALSE, 'shoes_running', 'shoes', 2),
    ('Boots', 'Tough and stylish!', cat_shoes, 200, 0, FALSE, 'shoes_boots', 'shoes', 3),
    ('Sandals', 'Perfect for summer!', cat_shoes, 80, 0, FALSE, 'shoes_sandals', 'shoes', 4),
    ('Light-up Shoes', 'Glow with every step!', cat_shoes, 0, 50, FALSE, 'shoes_lightup', 'shoes', 5);

  -- ============================================
  -- 8. SEED SHOP ITEMS - ACCESSORIES
  -- ============================================
  INSERT INTO avatar_items (name, description, category_id, price_coins, price_gems, is_free, item_icon, slot_type, display_order) VALUES
    ('Backpack', 'Carry all your stuff!', cat_accessories, 150, 0, FALSE, 'accessory_backpack', 'accessory', 1),
    ('Watch', 'Never be late!', cat_accessories, 180, 0, FALSE, 'accessory_watch', 'accessory', 2),
    ('Badge Collection', 'Show off your achievements!', cat_accessories, 100, 0, FALSE, 'accessory_badges', 'accessory', 3),
    ('Friendship Bracelet', 'Made with love!', cat_accessories, 0, 20, FALSE, 'accessory_bracelet', 'accessory', 4);

  RAISE NOTICE '✅ Shop items seeded successfully!';
END $$;

-- ============================================
-- SUCCESS MESSAGE
-- ============================================
DO $$
BEGIN
  RAISE NOTICE '✅ Avatar & Shop data seeded successfully!';
  RAISE NOTICE '📊 Created: 8 Avatars, 7 Categories, 30+ Shop Items';
END $$;














