-- ============================================================
-- WeAfrica Marketplace — Social Commerce Schema
-- Product videos, live selling, creator storefronts
-- ============================================================

-- ─── Product Videos (short-form, reels-style) ─────────────────
CREATE TABLE IF NOT EXISTS public.product_videos (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  product_id      TEXT REFERENCES public.products(id) ON DELETE CASCADE,
  seller_id       TEXT REFERENCES public.users(id),
  video_url       TEXT NOT NULL,
  thumbnail_url   TEXT,
  duration_seconds INTEGER DEFAULT 0,
  video_type      TEXT DEFAULT 'product_review', -- product_review, demo, unboxing, tutorial, behind_scenes
  caption         TEXT DEFAULT '',
  hashtags        JSONB DEFAULT '[]'::JSONB,
  view_count      INTEGER DEFAULT 0,
  like_count      INTEGER DEFAULT 0,
  share_count     INTEGER DEFAULT 0,
  comment_count   INTEGER DEFAULT 0,
  is_featured     BOOLEAN DEFAULT FALSE,
  moderation_status TEXT DEFAULT 'pending',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_product_videos_product ON public.product_videos(product_id);
CREATE INDEX idx_product_videos_seller ON public.product_videos(seller_id);

-- ─── Live Selling Sessions ───────────────────────────────────
CREATE TABLE IF NOT EXISTS public.live_sessions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id),
  title           TEXT NOT NULL DEFAULT 'Live Sale',
  description     TEXT DEFAULT '',
  thumbnail_url   TEXT,
  stream_url      TEXT,
  status          TEXT DEFAULT 'scheduled', -- scheduled, live, ended, cancelled
  scheduled_at    TIMESTAMPTZ,
  started_at      TIMESTAMPTZ,
  ended_at        TIMESTAMPTZ,
  peak_viewers    INTEGER DEFAULT 0,
  total_viewers   INTEGER DEFAULT 0,
  total_likes     INTEGER DEFAULT 0,
  total_comments  INTEGER DEFAULT 0,
  products_shown  JSONB DEFAULT '[]'::JSONB, -- array of product IDs shown
  total_sales     NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  is_promoted     BOOLEAN DEFAULT FALSE,
  country_code    TEXT DEFAULT 'KE',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_live_sessions_seller ON public.live_sessions(seller_id);
CREATE INDEX idx_live_sessions_status ON public.live_sessions(status);

-- ─── Live Chat Messages ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.live_chat_messages (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  session_id      TEXT REFERENCES public.live_sessions(id) ON DELETE CASCADE,
  user_id         TEXT REFERENCES public.users(id),
  display_name    TEXT DEFAULT '',
  message         TEXT NOT NULL,
  message_type    TEXT DEFAULT 'text', -- text, purchase_intent, product_pin, system
  product_id      TEXT, -- pinned product reference
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_live_chat_session ON public.live_chat_messages(session_id);

-- ─── Creator Storefronts ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.creator_storefronts (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id) UNIQUE,
  banner_url      TEXT,
  profile_video_url TEXT,
  bio             TEXT DEFAULT '',
  category        TEXT DEFAULT 'general', -- fashion, electronics, food, crafts, beauty, etc.
  theme_color     TEXT DEFAULT '#4CAF50',
  social_links    JSONB DEFAULT '{}'::JSONB,
  --  {
  --    "instagram": "@handle",
  --    "tiktok": "@handle",
  --    "whatsapp": "+254...",
  --    "youtube": "@channel"
  --  }
  total_followers INTEGER DEFAULT 0,
  total_products  INTEGER DEFAULT 0,
  total_videos    INTEGER DEFAULT 0,
  total_lives     INTEGER DEFAULT 0,
  avg_rating      NUMERIC(3,2) DEFAULT 0,
  is_featured     BOOLEAN DEFAULT FALSE,
  is_verified_creator BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Product Video Comments ──────────────────────────────────
CREATE TABLE IF NOT EXISTS public.video_comments (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  video_id        TEXT REFERENCES public.product_videos(id) ON DELETE CASCADE,
  user_id         TEXT REFERENCES public.users(id),
  display_name    TEXT DEFAULT '',
  comment         TEXT NOT NULL,
  like_count      INTEGER DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Social Feed (Shop while watching) ───────────────────────
CREATE TABLE IF NOT EXISTS public.social_feed_items (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  content_type    TEXT NOT NULL, -- product_video, live_session, featured_product, creator_highlight
  content_id      TEXT NOT NULL, -- ID of the referenced content
  seller_id       TEXT REFERENCES public.users(id),
  priority        INTEGER DEFAULT 0,
  country_code    TEXT DEFAULT 'KE',
  is_active       BOOLEAN DEFAULT TRUE,
  expires_at      TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_social_feed_country ON public.social_feed_items(country_code);
CREATE INDEX idx_social_feed_type ON public.social_feed_items(content_type);

-- ─── Live Session Analytics ──────────────────────────────────
CREATE TABLE IF NOT EXISTS public.live_analytics (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  session_id      TEXT REFERENCES public.live_sessions(id) ON DELETE CASCADE,
  viewer_count    INTEGER DEFAULT 0,
  like_count      INTEGER DEFAULT 0,
  comment_count   INTEGER DEFAULT 0,
  product_views   INTEGER DEFAULT 0,
  add_to_cart     INTEGER DEFAULT 0,
  purchases       INTEGER DEFAULT 0,
  revenue         NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  recorded_at     TIMESTAMPTZ DEFAULT NOW()
);