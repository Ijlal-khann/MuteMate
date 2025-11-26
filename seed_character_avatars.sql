-- ============================================
-- SEED CHARACTER AVATARS DATA
-- ============================================
-- Run this SQL in your Supabase SQL Editor
-- Update the character names and image_name values to match your actual image files

-- ============================================
-- POINTS CATEGORY CHARACTERS
-- ============================================
-- Using actual filenames from assets/characters/points/

INSERT INTO characters (name, description, image_name, price_coins, price_gems, currency_type, is_active, display_order) VALUES
('Doraemon', 'Blue robot cat character', 'doremon.png', 100, 0, 'points', true, 1),
('Pikachu', 'Yellow electric Pokemon', 'pikachu.png', 150, 0, 'points', true, 2),
('Hello Kitty', 'White cat with red bow', 'hellokitty.png', 120, 0, 'points', true, 3),
('SpongeBob', 'Yellow square sponge', 'spongebob.png', 140, 0, 'points', true, 4)
ON CONFLICT DO NOTHING;

-- ============================================
-- GEMS CATEGORY CHARACTERS (Premium)
-- ============================================
-- Using actual filenames from assets/characters/gems/

INSERT INTO characters (name, description, image_name, price_coins, price_gems, currency_type, is_active, display_order) VALUES
('Powerpuff Girls', 'Cartoon superhero girls', 'powerpuff.png', 0, 50, 'gems', true, 1),
('Tom', 'Gray cat from Tom and Jerry', 'tom.png', 0, 60, 'gems', true, 2),
('Jerry', 'Brown mouse from Tom and Jerry', 'jerry.png', 0, 60, 'gems', true, 3),
('Woody', 'Cowboy from Toy Story', 'woody.png', 0, 75, 'gems', true, 4),
('Buzz Lightyear', 'Space ranger from Toy Story', 'buzz.png', 0, 75, 'gems', true, 5)
ON CONFLICT DO NOTHING;

-- ============================================
-- VERIFY DATA
-- ============================================
-- Run this to see all inserted characters

SELECT 
  id,
  name,
  image_name,
  price_coins,
  price_gems,
  currency_type,
  display_order,
  is_active
FROM characters
ORDER BY currency_type, display_order;

-- ============================================
-- NOTES
-- ============================================
-- This script uses the actual filenames found in your assets folder:
-- Points: doremon.png, pikachu.png, hellokitty.png, spongebob.png
-- Gems: powerpuff.png, tom.png, jerry.png, woody.png, buzz.png
--
-- You can adjust:
-- - Prices (price_coins for points, price_gems for gems)
-- - Character names and descriptions
-- - display_order to control grid order
--
-- Just run this script in Supabase SQL Editor to insert all characters!

