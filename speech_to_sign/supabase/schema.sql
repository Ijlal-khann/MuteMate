-- ============================================================
-- Talk & Sign — Supabase Schema
-- Run this entire file in the Supabase SQL Editor
-- ============================================================

-- 1. Create table (safe to run multiple times)
CREATE TABLE IF NOT EXISTS asl_signs (
  id          SERIAL PRIMARY KEY,
  word        TEXT UNIQUE NOT NULL,
  filename    TEXT NOT NULL,
  category    TEXT,
  created_at  TIMESTAMP DEFAULT NOW()
);

-- 2. Clear old seed data and insert fresh rows matching actual video files.
--    IMPORTANT: filenames here match the RENAMED files you upload to Storage.
--    See the rename guide in supabase/upload_guide.md
DELETE FROM asl_signs;

INSERT INTO asl_signs (word, filename, category) VALUES
-- Emotions
('angry',    'angry.mp4',    'emotions'),
('happy',    'happy.mp4',    'emotions'),
('love',     'love.mp4',     'emotions'),
('sad',      'sad.mp4',      'emotions'),
('scared',   'scared.mp4',   'emotions'),
('sorry',    'sorry.mp4',    'emotions'),
('tired',    'tired.mp4',    'emotions'),

-- Greetings
('goodbye',   'goodbye.mp4',   'greetings'),
('hello',     'hello.mp4',     'greetings'),
('thank_you', 'thank_you.mp4', 'greetings'),

-- People / Pronouns
('dad',    'dad.mp4',    'people'),
('friend', 'friend.mp4', 'people'),
('i',      'i.mp4',      'pronouns'),
('mom',    'mom.mp4',    'people'),
('you',    'you.mp4',    'pronouns'),

-- Actions
('come',  'come.mp4',  'actions'),
('drink', 'drink.mp4', 'actions'),
('eat',   'eat.mp4',   'actions'),
('give',  'give.mp4',  'actions'),
('go',    'go.mp4',    'actions'),
('help',  'help.mp4',  'actions'),
('play',  'play.mp4',  'actions'),
('sleep', 'sleep.mp4', 'actions'),
('stop',  'stop.mp4',  'actions'),
('wash',  'wash.mp4',  'actions'),

-- Food & Drink
('apple',  'apple.mp4',  'food'),
('bread',  'bread.mp4',  'food'),
('cookie', 'cookie.mp4', 'food'),
('milk',   'milk.mp4',   'food'),
('water',  'water.mp4',  'food'),

-- Places & Objects
('book',    'book.mp4',    'objects'),
('home',    'home.mp4',    'places'),
('outside', 'outside.mp4', 'places'),
('school',  'school.mp4',  'places'),

-- Basics / Modifiers
('more',   'more.mp4',   'basics'),
('no',     'no.mp4',     'basics'),
('please', 'please.mp4', 'basics'),
('want',   'want.mp4',   'basics'),
('yes',    'yes.mp4',    'basics');
