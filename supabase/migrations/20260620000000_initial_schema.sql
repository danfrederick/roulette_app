-- Local Discovery Roulette — Supabase schema (MVP)
-- Apply via Supabase CLI: supabase db push

-- Interest tag vocabulary
CREATE TABLE IF NOT EXISTS interest_tags (
  id TEXT PRIMARY KEY,
  label TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'interest'
);

-- Users (extends Supabase auth.users)
CREATE TABLE IF NOT EXISTS user_profiles (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  preferred_radius_meters INTEGER NOT NULL DEFAULT 8000,
  budget_min NUMERIC(10,2) NOT NULL DEFAULT 0,
  budget_max NUMERIC(10,2) NOT NULL DEFAULT 50,
  home_region TEXT,
  accessibility_needs TEXT[] DEFAULT '{}',
  preferred_days TEXT[] DEFAULT '{}',
  onboarding_completed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS user_interest_tags (
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  tag_id TEXT REFERENCES interest_tags(id),
  weight NUMERIC(3,2) DEFAULT 1.0,
  PRIMARY KEY (user_id, tag_id)
);

CREATE TABLE IF NOT EXISTS user_vibe_tags (
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  tag_id TEXT NOT NULL,
  PRIMARY KEY (user_id, tag_id)
);

-- Normalized provider items cache
CREATE TABLE IF NOT EXISTS provider_items (
  id TEXT PRIMARY KEY,
  source TEXT NOT NULL,
  source_url TEXT NOT NULL,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  categories TEXT[] DEFAULT '{}',
  vibes TEXT[] DEFAULT '{}',
  image_url TEXT,
  start_at TIMESTAMPTZ,
  end_at TIMESTAMPTZ,
  timezone TEXT,
  price_min NUMERIC(10,2),
  price_max NUMERIC(10,2),
  currency TEXT DEFAULT 'USD',
  venue_name TEXT,
  address TEXT NOT NULL,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  accessibility TEXT[] DEFAULT '{}',
  age_restriction TEXT,
  booking_url TEXT,
  last_verified_at TIMESTAMPTZ NOT NULL,
  expires_at TIMESTAMPTZ,
  raw_payload JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_provider_items_geo ON provider_items (latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_provider_items_start ON provider_items (start_at);

-- Recommendation sessions
CREATE TABLE IF NOT EXISTS recommendation_sessions (
  id TEXT PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  algorithm_version TEXT NOT NULL DEFAULT 'v1',
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  location_precision TEXT NOT NULL DEFAULT 'approximate',
  time_window TEXT NOT NULL,
  radius_meters INTEGER NOT NULL,
  generated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS recommendation_impressions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id TEXT REFERENCES recommendation_sessions(id) ON DELETE CASCADE,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  item_id TEXT REFERENCES provider_items(id),
  lane TEXT NOT NULL,
  position INTEGER NOT NULL,
  shown_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS item_feedback (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  session_id TEXT,
  item_id TEXT NOT NULL,
  action TEXT NOT NULL,
  source_surface TEXT,
  request_id TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_feedback_idempotent
  ON item_feedback (user_id, item_id, action, request_id)
  WHERE request_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS saved_items (
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  item_id TEXT REFERENCES provider_items(id),
  saved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, item_id)
);

CREATE TABLE IF NOT EXISTS provider_sync_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source TEXT NOT NULL,
  status TEXT NOT NULL,
  items_fetched INTEGER DEFAULT 0,
  error_count INTEGER DEFAULT 0,
  synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS content_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  item_id TEXT NOT NULL,
  reason TEXT,
  details TEXT,
  status TEXT NOT NULL DEFAULT 'open',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Row Level Security
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_interest_tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_vibe_tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE saved_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE item_feedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE recommendation_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE recommendation_impressions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users manage own profile" ON user_profiles
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users manage own interests" ON user_interest_tags
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users manage own vibes" ON user_vibe_tags
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users manage own saves" ON saved_items
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users manage own feedback" ON item_feedback
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users read own sessions" ON recommendation_sessions
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users read own impressions" ON recommendation_impressions
  FOR SELECT USING (auth.uid() = user_id);

-- Seed interest tags
INSERT INTO interest_tags (id, label) VALUES
  ('live_music', 'Live Music'),
  ('art', 'Art'),
  ('fitness', 'Fitness'),
  ('outdoors', 'Outdoors'),
  ('coffee', 'Coffee'),
  ('museums', 'Museums'),
  ('volunteering', 'Volunteering'),
  ('food', 'Food'),
  ('classes', 'Classes'),
  ('nightlife', 'Nightlife'),
  ('family_friendly', 'Family Friendly')
ON CONFLICT (id) DO NOTHING;
