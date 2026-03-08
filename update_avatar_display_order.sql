-- Fix Display Order: Default Hero should appear first

UPDATE avatars SET display_order = 1 WHERE name = 'Default Hero';
UPDATE avatars SET display_order = 2 WHERE name = 'Urban Explorer';
UPDATE avatars SET display_order = 3 WHERE name = 'Tech Specialist';
UPDATE avatars SET display_order = 4 WHERE name = 'Adventure Seeker';
UPDATE avatars SET display_order = 5 WHERE name = 'Creative Artist';
UPDATE avatars SET display_order = 6 WHERE name = 'Science Whiz';
UPDATE avatars SET display_order = 7 WHERE name = 'Sports Star';
UPDATE avatars SET display_order = 8 WHERE name = 'Music Lover';

-- Verify the order
SELECT name, display_order, is_free, price_coins, price_gems 
FROM avatars 
ORDER BY display_order;














