-- ============================================
-- QUICK FIX: Seed at least one avatar for Fluttermoji system
-- Run this in Supabase SQL Editor if you get "No avatars found" error
-- ============================================

-- Insert Default Hero avatar if it doesn't exist
INSERT INTO avatars (name, description, price_coins, price_gems, is_free, avatar_icon, display_order, is_active)
SELECT 
  'Default Hero', 
  'Your friendly starting character! Perfect for beginners.', 
  0, 0, TRUE, 'avatar_hero', 1, TRUE
WHERE NOT EXISTS (
  SELECT 1 FROM avatars WHERE name = 'Default Hero'
);

-- Verify it was inserted
SELECT id, name, is_free FROM avatars WHERE name = 'Default Hero';

