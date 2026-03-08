-- ============================================================
-- FACE EMBEDDINGS SCHEMA FOR SUPABASE
-- ============================================================
-- Run this SQL in your Supabase SQL Editor:
-- Dashboard → SQL Editor → New Query → Paste → Run
-- ============================================================

-- 1. FACE_EMBEDDINGS TABLE
-- Stores one face embedding vector per user (upserted on every login)
CREATE TABLE IF NOT EXISTS face_embeddings (
  id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  embedding_vector JSONB       NOT NULL,   -- 128-float array from face-api.js or ML Kit
  created_at       TIMESTAMPTZ DEFAULT NOW(),
  updated_at       TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id)   -- one embedding per user, upserted on every login
);

-- 2. INDEXES
CREATE INDEX IF NOT EXISTS idx_face_embeddings_user_id
  ON face_embeddings(user_id);

-- 3. ROW LEVEL SECURITY
ALTER TABLE face_embeddings ENABLE ROW LEVEL SECURITY;

-- Users can read their own embedding
CREATE POLICY "face_embeddings_select"
  ON face_embeddings FOR SELECT
  USING (auth.uid() = user_id);

-- Users can insert their own embedding
CREATE POLICY "face_embeddings_insert"
  ON face_embeddings FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Users can update their own embedding
CREATE POLICY "face_embeddings_update"
  ON face_embeddings FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Users can delete their own embedding (needed for parent reset)
CREATE POLICY "face_embeddings_delete"
  ON face_embeddings FOR DELETE
  USING (auth.uid() = user_id);

-- 4. AUTO-UPDATE updated_at TRIGGER
CREATE OR REPLACE FUNCTION update_face_embeddings_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS face_embeddings_updated_at ON face_embeddings;
CREATE TRIGGER face_embeddings_updated_at
  BEFORE UPDATE ON face_embeddings
  FOR EACH ROW EXECUTE FUNCTION update_face_embeddings_updated_at();

-- 5. PERMISSIONS
GRANT ALL ON face_embeddings TO anon, authenticated;

-- ============================================================
-- VERIFICATION (run after applying schema to confirm):
-- SELECT * FROM face_embeddings LIMIT 5;
-- ============================================================
