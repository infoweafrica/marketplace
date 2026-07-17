-- User activities table: tracks every behavioral signal
-- for the WeAfrica recommendation engine
CREATE TABLE IF NOT EXISTS user_activities (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  activity_type TEXT NOT NULL CHECK (activity_type IN (
    'search', 'view', 'save', 'chat', 'purchase',
    'apply_job', 'book_service', 'make_offer', 'share',
    'category_open', 'time_spent', 'click'
  )),
  target_type   TEXT NOT NULL CHECK (target_type IN (
    'product', 'vehicle', 'vehicle_part', 'property',
    'job', 'service', 'agriculture', 'business', 'category'
  )),
  target_id     UUID,
  metadata      JSONB DEFAULT '{}'::jsonb,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for fast querying
CREATE INDEX IF NOT EXISTS idx_activities_user
  ON user_activities (user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_activities_type
  ON user_activities (activity_type, target_type, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_activities_target
  ON user_activities (target_id, activity_type);

-- User interest profiles: pre-computed interest vectors
-- updated whenever a significant activity occurs
CREATE TABLE IF NOT EXISTS user_interest_profiles (
  user_id           UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  top_categories    TEXT[]   DEFAULT '{}'::text[],
  top_keywords      TEXT[]   DEFAULT '{}'::text[],
  top_locations     TEXT[]   DEFAULT '{}'::text[],
  favorite_sellers  UUID[]   DEFAULT '{}'::uuid[],
  price_range_min   NUMERIC DEFAULT 0,
  price_range_max   NUMERIC DEFAULT 0,
  activity_count    INT     DEFAULT 0,
  last_updated      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_interests_categories
  ON user_interest_profiles USING GIN (top_categories);

CREATE INDEX IF NOT EXISTS idx_interests_keywords
  ON user_interest_profiles USING GIN (top_keywords);

-- Recommendation cache: pre-computed recommendations per user per section
CREATE TABLE IF NOT EXISTS recommendation_cache (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  section       TEXT NOT NULL CHECK (section IN (
    'home_feed', 'listing_detail', 'search_results',
    'saved_items', 'post_checkout', 'post_chat',
    'post_job_apply', 'category_feed'
  )),
  target_type   TEXT NOT NULL,
  target_ids    UUID[] NOT NULL DEFAULT '{}'::uuid[],
  scores        NUMERIC[] DEFAULT '{}'::numeric[],
  expires_at    TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '1 hour'),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, section, target_type)
);

CREATE INDEX IF NOT EXISTS idx_rec_cache_user
  ON recommendation_cache (user_id, section);