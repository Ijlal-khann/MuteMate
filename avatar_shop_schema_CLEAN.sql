-- ============================================
-- MUTEMATE AVATAR & SHOP SYSTEM SCHEMA (CLEAN VERSION)
-- This will DROP existing tables and recreate them
-- ============================================

-- ============================================
-- DROP EXISTING TABLES (if they exist)
-- ============================================
DROP TABLE IF EXISTS user_equipped_items CASCADE;
DROP TABLE IF EXISTS user_inventory CASCADE;
DROP TABLE IF EXISTS user_avatars CASCADE;
DROP TABLE IF EXISTS avatar_items CASCADE;
DROP TABLE IF EXISTS avatars CASCADE;
DROP TABLE IF EXISTS item_categories CASCADE;

-- ============================================
-- 1. ITEM CATEGORIES TABLE (Create First - Referenced by avatar_items)
-- ============================================
CREATE TABLE item_categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(50) NOT NULL UNIQUE,
  icon_name VARCHAR(50) NOT NULL,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- 2. AVATARS TABLE (8 Base Characters)
-- ============================================
CREATE TABLE avatars (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(100) NOT NULL,
  description TEXT,
  price_coins INTEGER NOT NULL DEFAULT 0,
  price_gems INTEGER NOT NULL DEFAULT 0,
  is_free BOOLEAN DEFAULT FALSE,
  avatar_icon VARCHAR(255) NOT NULL,
  display_order INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- 3. AVATAR ITEMS TABLE (Shop Items)
-- ============================================
CREATE TABLE avatar_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(100) NOT NULL,
  description TEXT,
  category_id UUID REFERENCES item_categories(id) ON DELETE SET NULL,
  price_coins INTEGER NOT NULL DEFAULT 0,
  price_gems INTEGER NOT NULL DEFAULT 0,
  is_free BOOLEAN DEFAULT FALSE,
  item_icon VARCHAR(255) NOT NULL,
  slot_type VARCHAR(50) NOT NULL,
  unlock_condition_type VARCHAR(50),
  unlock_condition_value VARCHAR(100),
  is_active BOOLEAN DEFAULT TRUE,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- 4. USER AVATARS TABLE (User's Selected Avatar)
-- ============================================
CREATE TABLE user_avatars (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  avatar_id UUID NOT NULL REFERENCES avatars(id) ON DELETE CASCADE,
  skin_tone INTEGER NOT NULL DEFAULT 1,
  selected_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(user_id)
);

-- ============================================
-- 5. USER INVENTORY TABLE (Owned Items)
-- ============================================
CREATE TABLE user_inventory (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES avatar_items(id) ON DELETE CASCADE,
  purchased_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  purchase_price_coins INTEGER DEFAULT 0,
  purchase_price_gems INTEGER DEFAULT 0,
  UNIQUE(user_id, item_id)
);

-- ============================================
-- 6. USER EQUIPPED ITEMS TABLE (Currently Equipped)
-- ============================================
CREATE TABLE user_equipped_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES avatar_items(id) ON DELETE CASCADE,
  slot_type VARCHAR(50) NOT NULL,
  equipped_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(user_id, slot_type)
);

-- ============================================
-- INDEXES for Performance
-- ============================================
CREATE INDEX idx_user_avatars_user_id ON user_avatars(user_id);
CREATE INDEX idx_user_inventory_user_id ON user_inventory(user_id);
CREATE INDEX idx_user_equipped_items_user_id ON user_equipped_items(user_id);
CREATE INDEX idx_avatar_items_category ON avatar_items(category_id);
CREATE INDEX idx_avatar_items_slot ON avatar_items(slot_type);

-- ============================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS
ALTER TABLE item_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE avatars ENABLE ROW LEVEL SECURITY;
ALTER TABLE avatar_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_avatars ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_inventory ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_equipped_items ENABLE ROW LEVEL SECURITY;

-- Item Categories: Public read, admin write
CREATE POLICY "Categories are viewable by everyone"
  ON item_categories FOR SELECT
  USING (true);

CREATE POLICY "Categories can be managed by admins"
  ON item_categories FOR ALL
  USING (EXISTS (
    SELECT 1 FROM users WHERE users.id = auth.uid() AND users.role = 'admin'
  ));

-- Avatars: Public read, admin write
CREATE POLICY "Avatars are viewable by everyone"
  ON avatars FOR SELECT
  USING (true);

CREATE POLICY "Avatars can be managed by admins"
  ON avatars FOR ALL
  USING (EXISTS (
    SELECT 1 FROM users WHERE users.id = auth.uid() AND users.role = 'admin'
  ));

-- Avatar Items: Public read, admin write
CREATE POLICY "Items are viewable by everyone"
  ON avatar_items FOR SELECT
  USING (true);

CREATE POLICY "Items can be managed by admins"
  ON avatar_items FOR ALL
  USING (EXISTS (
    SELECT 1 FROM users WHERE users.id = auth.uid() AND users.role = 'admin'
  ));

-- User Avatars: Users can read/write their own
CREATE POLICY "Users can view their own avatar"
  ON user_avatars FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own avatar"
  ON user_avatars FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own avatar"
  ON user_avatars FOR UPDATE
  USING (auth.uid() = user_id);

-- User Inventory: Users can read their own, insert via purchase
CREATE POLICY "Users can view their own inventory"
  ON user_inventory FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can add to their own inventory"
  ON user_inventory FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- User Equipped Items: Users can read/write their own
CREATE POLICY "Users can view their equipped items"
  ON user_equipped_items FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their equipped items"
  ON user_equipped_items FOR ALL
  USING (auth.uid() = user_id);

-- ============================================
-- UPDATED_AT TRIGGER FUNCTION
-- ============================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to tables
CREATE TRIGGER update_avatars_updated_at
  BEFORE UPDATE ON avatars
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_avatar_items_updated_at
  BEFORE UPDATE ON avatar_items
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- SUCCESS MESSAGE
-- ============================================
DO $$
BEGIN
  RAISE NOTICE '✅ Avatar & Shop schema created successfully!';
  RAISE NOTICE '📊 Created 6 tables with proper RLS policies';
  RAISE NOTICE '👉 Next step: Run seed_avatar_shop_data.sql';
END $$;














