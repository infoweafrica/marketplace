-- ============================================================
-- WeAfrica Marketplace — Seller Growth & Tier System
-- Badges, achievement levels, seller progression
-- ============================================================

-- ─── Seller Tiers (Bronze, Silver, Gold, Platinum) ───────────
CREATE TABLE IF NOT EXISTS public.seller_tiers (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name            TEXT NOT NULL, -- bronze, silver, gold, platinum
  display_name    TEXT NOT NULL, -- Bronze Seller, Silver Seller, Gold Verified, Platinum Elite
  min_sales       INTEGER DEFAULT 0,
  min_rating      NUMERIC(3,2) DEFAULT 0,
  min_trust_score INTEGER DEFAULT 0,
  min_products    INTEGER DEFAULT 0,
  commission_discount_pct NUMERIC(5,2) DEFAULT 0, -- % discount on platform commission
  max_listings    INTEGER DEFAULT 50,
  featured_slots  INTEGER DEFAULT 0,
  priority_boost  INTEGER DEFAULT 0, -- search ranking boost
  badge_icon_url  TEXT,
  badge_color     TEXT DEFAULT '#CD7F32',
  is_premium      BOOLEAN DEFAULT FALSE,
  requires_kyc   BOOLEAN DEFAULT TRUE,
  sort_order      INTEGER DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed default tiers
INSERT INTO public.seller_tiers (name, display_name, min_sales, min_rating, min_trust_score, min_products, commission_discount_pct, max_listings, featured_slots, priority_boost, badge_color, requires_kyc, sort_order) VALUES
  ('bronze',   '🥉 Bronze Seller',     0,  0,   0,   0,  0,   50,  0, 0,  '#CD7F32', true,  1),
  ('silver',   '🥈 Silver Seller',     10, 3.5, 50,  5,  5,  100,  1, 5,  '#C0C0C0', true,  2),
  ('gold',     '🥇 Gold Verified',     50, 4.0, 70,  20, 10,  200,  3, 10, '#FFD700', true,  3),
  ('platinum', '💎 Platinum Elite',   200, 4.5, 85,  50, 15,  500,  5, 20, '#E5E4E2', true,  4)
ON CONFLICT (id) DO NOTHING;

-- Add tier to users
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS seller_tier TEXT DEFAULT 'bronze';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS tier_achieved_at TIMESTAMPTZ;

-- ─── Achievement Badges ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.achievement_badges (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name            TEXT NOT NULL, -- 'first_sale', 'hundred_sales', 'fast_shipper', etc.
  display_name    TEXT NOT NULL,
  description     TEXT DEFAULT '',
  icon_emoji      TEXT DEFAULT '🏆',
  category        TEXT DEFAULT 'sales', -- sales, trust, engagement, social, delivery
  required_value  INTEGER DEFAULT 1,
  reward_coins    INTEGER DEFAULT 0,
  sort_order      INTEGER DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed achievement badges
INSERT INTO public.achievement_badges (name, display_name, description, icon_emoji, category, required_value, reward_coins, sort_order) VALUES
  ('first_sale',       'First Sale',         'Complete your first sale',              '🎉', 'sales',       1,    50,  1),
  ('ten_sales',        'Rising Star',        'Complete 10 successful sales',           '⭐', 'sales',      10,   100,  2),
  ('fifty_sales',      'Top Seller',         'Complete 50 successful sales',           '🌟', 'sales',      50,   250,  3),
  ('hundred_sales',    'Sales Champion',     'Complete 100 successful sales',          '🏆', 'sales',     100,   500,  4),
  ('five_hundred_sales','Marketplace Legend','Complete 500 successful sales',          '👑', 'sales',     500,  1000,  5),
  ('fast_shipper',     'Fast Shipper',       'Average delivery under 24 hours',        '🚀', 'delivery',     1,   50,  6),
  ('top_rated',        'Top Rated',          'Maintain a 4.5+ star rating',            '💎', 'trust',        1,  100,  7),
  ('verified_pro',     'Verified Pro',       'Complete identity & business verification','🛡️', 'trust',     1,  100,  8),
  ('social_creator',   'Social Creator',     'Post 5 product videos',                  '🎬', 'social',       5,   75,  9),
  ('live_seller',      'Live Seller',        'Host a live selling session',            '📺', 'social',       1,   50, 10),
  ('referral_master',  'Referral Master',    'Refer 10 new sellers',                   '🤝', 'engagement',  10,  200, 11),
  ('quick_responder',  'Quick Responder',    'Avg response time under 5 minutes',      '⚡', 'engagement',    1,   50, 12)
ON CONFLICT (id) DO NOTHING;

-- ─── Seller Achievements (earned badges) ─────────────────────
CREATE TABLE IF NOT EXISTS public.seller_achievements (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  badge_id        TEXT REFERENCES public.achievement_badges(id),
  progress        INTEGER DEFAULT 0,
  is_completed    BOOLEAN DEFAULT FALSE,
  completed_at    TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(seller_id, badge_id)
);

CREATE INDEX idx_seller_achievements_seller ON public.seller_achievements(seller_id);

-- ─── Seller Stats Snapshot (for tier evaluation) ─────────────
CREATE TABLE IF NOT EXISTS public.seller_stats (
  seller_id       TEXT PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
  total_sales     INTEGER DEFAULT 0,
  total_revenue   NUMERIC(14,2) DEFAULT 0,
  avg_rating      NUMERIC(3,2) DEFAULT 0,
  total_products  INTEGER DEFAULT 0,
  active_products INTEGER DEFAULT 0,
  total_videos    INTEGER DEFAULT 0,
  total_live_sessions INTEGER DEFAULT 0,
  total_followers INTEGER DEFAULT 0,
  avg_response_minutes INTEGER DEFAULT 0,
  avg_delivery_hours   INTEGER DEFAULT 0,
  current_tier    TEXT DEFAULT 'bronze',
  tier_progress_pct NUMERIC(5,2) DEFAULT 0, -- % progress to next tier
  next_tier       TEXT DEFAULT 'silver',
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Top Sellers Leaderboard (materialized daily) ────────────
CREATE TABLE IF NOT EXISTS public.seller_leaderboard (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id),
  seller_name     TEXT DEFAULT '',
  country_code    TEXT DEFAULT 'KE',
  category        TEXT DEFAULT 'all',
  rank            INTEGER DEFAULT 0,
  score           INTEGER DEFAULT 0, -- composite score: sales*10 + rating*5 + videos*2 + followers
  total_sales     INTEGER DEFAULT 0,
  period          TEXT DEFAULT 'weekly', -- weekly, monthly, all_time
  period_start    TIMESTAMPTZ,
  period_end      TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_leaderboard_country ON public.seller_leaderboard(country_code, period);