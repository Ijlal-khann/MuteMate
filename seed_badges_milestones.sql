-- ============================================
-- SEED DATA: BADGES AND MILESTONES
-- ============================================
-- Run this SQL in your Supabase SQL Editor
-- This creates initial badges and milestones for the rewards system

-- ============================================
-- BADGES (10 Initial Badges)
-- ============================================
INSERT INTO badges (name, description, icon_name, condition_type, condition_value, reward_points, reward_gems, is_active) VALUES
  (
    'First Steps',
    'Complete your first quiz and start your sign language journey!',
    'emoji_events',
    'complete_quizzes',
    1,
    50,
    0,
    true
  ),
  (
    'Perfect Score',
    'Achieve 100% accuracy on any quiz. Show your mastery!',
    'stars',
    'perfect_quiz',
    1,
    100,
    5,
    true
  ),
  (
    'Quiz Enthusiast',
    'Complete 5 quizzes. You''re getting the hang of it!',
    'school',
    'complete_quizzes',
    5,
    75,
    0,
    true
  ),
  (
    'Quiz Master',
    'Complete 10 quizzes. You''re a true quiz champion!',
    'workspace_premium',
    'complete_quizzes',
    10,
    200,
    10,
    true
  ),
  (
    'Point Collector',
    'Earn 500 total points. Keep up the great work!',
    'monetization_on',
    'earn_points',
    500,
    75,
    0,
    true
  ),
  (
    'Point Millionaire',
    'Earn 1000 total points. You''re unstoppable!',
    'savings',
    'earn_points',
    1000,
    150,
    15,
    true
  ),
  (
    'Gem Hunter',
    'Collect 50 gems. Shiny treasures await!',
    'diamond',
    'earn_gems',
    50,
    100,
    0,
    true
  ),
  (
    'Badge Collector',
    'Earn 5 badges. You love achievements!',
    'military_tech',
    'total_badges',
    5,
    125,
    10,
    true
  ),
  (
    'Dedicated Learner',
    'Complete 3 lessons. Education is your priority!',
    'menu_book',
    'complete_lessons',
    3,
    60,
    0,
    true
  ),
  (
    'Knowledge Seeker',
    'Complete 10 lessons. Your dedication inspires us!',
    'auto_stories',
    'complete_lessons',
    10,
    180,
    20,
    true
  );

-- Check if badges already exist before inserting
-- If you need to re-run this, either:
-- 1. Delete existing badges first: DELETE FROM badges WHERE name IN ('First Steps', 'Perfect Score', ...);
-- 2. Or just ignore duplicate errors

-- ============================================
-- MILESTONES (6 Progressive Milestones)
-- ============================================
INSERT INTO milestones (name, description, condition_type, condition_value, reward_points, reward_gems, motivational_message, is_active, display_order) VALUES
  (
    'Beginner''s Journey',
    'Reach your first 100 points milestone',
    'total_points',
    100,
    25,
    5,
    '🎉 Amazing start! You''re on your way to becoming a sign language expert!',
    true,
    1
  ),
  (
    'Rising Star',
    'Accumulate 300 total points',
    'total_points',
    300,
    50,
    10,
    '⭐ You''re rising fast! Your dedication is truly impressive!',
    true,
    2
  ),
  (
    'Expert Level',
    'Reach the expert level with 500 points',
    'total_points',
    500,
    100,
    15,
    '🏆 Expert status achieved! You''re mastering sign language!',
    true,
    3
  ),
  (
    'Master Level',
    'Achieve master status with 1000 points',
    'total_points',
    1000,
    200,
    25,
    '👑 Master level reached! Your skills are exceptional!',
    true,
    4
  ),
  (
    'Champion Level',
    'Become a champion with 2000 points',
    'total_points',
    2000,
    400,
    50,
    '💪 Champion crowned! You''re an inspiration to others!',
    true,
    5
  ),
  (
    'Legend Level',
    'Enter legendary status with 5000 points',
    'total_points',
    5000,
    1000,
    100,
    '🌟 LEGENDARY! You''ve achieved what few dare to dream! Incredible!',
    true,
    6
  );

-- ============================================
-- VERIFICATION QUERIES
-- ============================================
-- Run these to verify the data was inserted correctly

-- Count badges
-- SELECT COUNT(*) as badge_count FROM badges WHERE is_active = true;

-- Count milestones  
-- SELECT COUNT(*) as milestone_count FROM milestones WHERE is_active = true;

-- View all badges
-- SELECT name, description, reward_points, reward_gems FROM badges ORDER BY created_at;

-- View all milestones
-- SELECT name, description, condition_value as points_required, reward_points, reward_gems 
-- FROM milestones ORDER BY display_order;

