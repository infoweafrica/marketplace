-- ============================================================
-- WeAfrica Marketplace — Supabase Schema v2
-- "Fastest local marketplace in Africa"
-- Run this in your Supabase SQL Editor:
-- https://lboozifkhxuknllmnqhp.supabase.com → SQL Editor → New Query
-- ============================================================

-- Enable UUID generation
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ─── Users table ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.users (
  id          TEXT PRIMARY KEY,
  phone_number TEXT DEFAULT '',
  display_name TEXT,
  photo_url   TEXT,
  email       TEXT,
  role        TEXT DEFAULT 'buyer',
  country_code TEXT DEFAULT 'KE',
  currency_code TEXT DEFAULT 'KES',
  language_code TEXT DEFAULT 'en',
  fcm_token   TEXT,
  fcm_token_updated_at TIMESTAMPTZ,
  is_verified BOOLEAN DEFAULT TRUE,
  id_verified BOOLEAN DEFAULT FALSE,
  -- Trust Score
  trust_score INTEGER DEFAULT 50,
  trust_score_details JSONB DEFAULT '{}'::JSONB,
  -- Seller stats
  total_listings INTEGER DEFAULT 0,
  successful_sales INTEGER DEFAULT 0,
  cancellation_count INTEGER DEFAULT 0,
  no_show_count INTEGER DEFAULT 0,
  response_rate NUMERIC(5,2) DEFAULT 0,
  avg_response_time_seconds INTEGER DEFAULT 0,
  -- Buyer stats
  successful_pickups INTEGER DEFAULT 0,
  on_time_arrival_rate NUMERIC(5,2) DEFAULT 0,
  buyer_no_show_count INTEGER DEFAULT 0,
  -- Pro seller
  is_pro_seller BOOLEAN DEFAULT FALSE,
  pro_seller_since TIMESTAMPTZ,
  store_banner_url TEXT,
  business_hours TEXT,
  -- Preferences
  lightweight_mode BOOLEAN DEFAULT FALSE,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  last_login_at TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Categories table ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.categories (
  id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name        TEXT NOT NULL,
  icon_url    TEXT,
  description TEXT,
  product_count INTEGER DEFAULT 0,
  sort_order  INTEGER DEFAULT 0,
  risk_level  TEXT DEFAULT 'low',  -- low, medium, high
  risk_recommendation TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Products table ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.products (
  id            TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name          TEXT NOT NULL,
  description   TEXT DEFAULT '',
  price         NUMERIC(12,2) DEFAULT 0,
  currency      TEXT DEFAULT 'KES',
  image_urls    JSONB DEFAULT '[]'::JSONB,
  category_id   TEXT REFERENCES public.categories(id),
  category_name TEXT DEFAULT '',
  seller_id     TEXT REFERENCES public.users(id),
  seller_name   TEXT DEFAULT '',
  seller_trust_score INTEGER DEFAULT 50,
  stock_quantity INTEGER DEFAULT 1,
  is_available  BOOLEAN DEFAULT TRUE,
  -- New fields for launch
  is_urgent     BOOLEAN DEFAULT FALSE,
  urgent_reason TEXT, -- 'need_money_today', 'moving_out', 'must_sell_this_week'
  urgent_expires_at TIMESTAMPTZ,
  is_real_photo  BOOLEAN DEFAULT FALSE,
  photo_metadata JSONB DEFAULT '{}'::JSONB,
  pickup_available_today BOOLEAN DEFAULT FALSE,
  seller_online BOOLEAN DEFAULT FALSE,
  safe_meetup_points JSONB DEFAULT '[]'::JSONB,
  delivery_available BOOLEAN DEFAULT FALSE,
  delivery_risk_level TEXT DEFAULT 'low',
  area_price_avg NUMERIC(12,2),
  area_price_lowest NUMERIC(12,2),
  area_similar_count INTEGER DEFAULT 0,
  -- Standard
  rating        NUMERIC(3,2),
  review_count  INTEGER DEFAULT 0,
  location      TEXT,
  area          TEXT,
  country_code  TEXT DEFAULT 'KE',
  latitude      NUMERIC(10,7),
  longitude     NUMERIC(10,7),
  view_count    INTEGER DEFAULT 0,
  share_count   INTEGER DEFAULT 0,
  voice_note_urls JSONB DEFAULT '[]'::JSONB,
  moderation_status TEXT DEFAULT 'pending',
  rejection_reason TEXT,
  -- Expiry
  expires_at    TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '7 days'),
  auto_renewed  BOOLEAN DEFAULT FALSE,
  created_at    TIMESTAMPTZ DEFAULT NOW(),
  updated_at    TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Orders table ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.orders (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  buyer_id        TEXT REFERENCES public.users(id),
  buyer_name      TEXT DEFAULT '',
  buyer_phone     TEXT DEFAULT '',
  seller_id       TEXT REFERENCES public.users(id),
  seller_name     TEXT DEFAULT '',
  items           JSONB DEFAULT '[]'::JSONB,
  total_amount    NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  status          TEXT DEFAULT 'pending',
  payment_status  TEXT DEFAULT 'unpaid',
  transaction_id  TEXT,
  shipping_address TEXT,
  delivery_method TEXT DEFAULT 'pickup', -- pickup, seller_delivery, driver
  safe_meetup_point TEXT,
  delivery_risk_level TEXT DEFAULT 'low',
  delivery_notes  TEXT,
  is_no_show      BOOLEAN DEFAULT FALSE,
  no_show_reported_by TEXT,
  no_show_reported_at TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Payments table ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.payments (
  id                TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  transaction_id    TEXT NOT NULL,
  order_id          TEXT REFERENCES public.orders(id),
  amount            NUMERIC(12,2) DEFAULT 0,
  currency          TEXT DEFAULT 'KES',
  phone_number      TEXT,
  provider          TEXT DEFAULT 'flutterwave',
  status            TEXT DEFAULT 'pending',
  raw_response      JSONB DEFAULT '{}'::JSONB,
  callback_data     JSONB DEFAULT '{}'::JSONB,
  callback_received_at TIMESTAMPTZ,
  verified_at       TIMESTAMPTZ,
  created_at        TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Disputes table ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.disputes (
  id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  order_id    TEXT REFERENCES public.orders(id),
  raised_by   TEXT REFERENCES public.users(id),
  reason      TEXT DEFAULT '',
  status      TEXT DEFAULT 'pending',
  resolution  TEXT,
  resolved_at TIMESTAMPTZ,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Chats table ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.chats (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  product_id      TEXT REFERENCES public.products(id),
  buyer_id        TEXT REFERENCES public.users(id),
  seller_id       TEXT REFERENCES public.users(id),
  last_message    TEXT DEFAULT '',
  last_message_at TIMESTAMPTZ DEFAULT NOW(),
  buyer_unread    INTEGER DEFAULT 0,
  seller_unread   INTEGER DEFAULT 0,
  is_active       BOOLEAN DEFAULT TRUE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Messages table ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.messages (
  id            TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  chat_id       TEXT REFERENCES public.chats(id) ON DELETE CASCADE,
  sender_id     TEXT REFERENCES public.users(id),
  message_type  TEXT DEFAULT 'text', -- text, voice, image, price_offer, location, system
  text_content  TEXT DEFAULT '',
  voice_url     TEXT,
  voice_duration_seconds INTEGER,
  voice_transcription TEXT,
  image_url     TEXT,
  price_offer   NUMERIC(12,2),
  location_data JSONB,
  is_read       BOOLEAN DEFAULT FALSE,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Community Flags table ────────────────────────────────
CREATE TABLE IF NOT EXISTS public.community_flags (
  id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  product_id  TEXT REFERENCES public.products(id),
  flagged_by  TEXT REFERENCES public.users(id),
  reason      TEXT NOT NULL, -- fake_scam, already_sold, wrong_category, stock_photo, prohibited, spam
  description TEXT,
  status      TEXT DEFAULT 'pending', -- pending, confirmed, dismissed
  reviewed_by TEXT,
  reviewed_at TIMESTAMPTZ,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Market Insights table ────────────────────────────────
CREATE TABLE IF NOT EXISTS public.market_insights (
  id            TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  country_code  TEXT DEFAULT 'KE',
  area          TEXT,
  category_id   TEXT REFERENCES public.categories(id),
  period        TEXT DEFAULT 'daily', -- daily, weekly
  total_listings INTEGER DEFAULT 0,
  total_sold    INTEGER DEFAULT 0,
  avg_price     NUMERIC(12,2) DEFAULT 0,
  lowest_price  NUMERIC(12,2) DEFAULT 0,
  highest_price NUMERIC(12,2) DEFAULT 0,
  demand_change_percent NUMERIC(5,2) DEFAULT 0,
  best_time_to_post TEXT,
  record_date   DATE DEFAULT CURRENT_DATE,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Offline Drafts table (sync) ──────────────────────────
CREATE TABLE IF NOT EXISTS public.offline_drafts (
  id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id     TEXT REFERENCES public.users(id),
  draft_data  JSONB NOT NULL DEFAULT '{}'::JSONB,
  image_paths JSONB DEFAULT '[]'::JSONB,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  synced_at   TIMESTAMPTZ,
  expires_at  TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '7 days')
);

-- ─── Safe Meetup Points table ─────────────────────────────
CREATE TABLE IF NOT EXISTS public.safe_meetup_points (
  id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name        TEXT NOT NULL,
  description TEXT,
  address     TEXT,
  country_code TEXT DEFAULT 'KE',
  area        TEXT,
  latitude    NUMERIC(10,7) NOT NULL,
  longitude   NUMERIC(10,7) NOT NULL,
  is_verified BOOLEAN DEFAULT FALSE,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── No-Show Reports table ────────────────────────────────
CREATE TABLE IF NOT EXISTS public.no_show_reports (
  id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  order_id    TEXT REFERENCES public.orders(id),
  reported_by TEXT REFERENCES public.users(id),
  reported_user_id TEXT REFERENCES public.users(id),
  report_type TEXT DEFAULT 'seller_reports_buyer', -- seller_reports_buyer, buyer_reports_seller
  description TEXT,
  status      TEXT DEFAULT 'pending',
  penalty_applied BOOLEAN DEFAULT FALSE,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Indexes for fast queries ─────────────────────────────

-- Products
CREATE INDEX IF NOT EXISTS idx_products_category   ON public.products(category_id);
CREATE INDEX IF NOT EXISTS idx_products_seller      ON public.products(seller_id);
CREATE INDEX IF NOT EXISTS idx_products_country     ON public.products(country_code);
CREATE INDEX IF NOT EXISTS idx_products_available   ON public.products(is_available);
CREATE INDEX IF NOT EXISTS idx_products_urgent      ON public.products(is_urgent);
CREATE INDEX IF NOT EXISTS idx_products_pickup      ON public.products(pickup_available_today);
CREATE INDEX IF NOT EXISTS idx_products_area        ON public.products(area);
CREATE INDEX IF NOT EXISTS idx_products_location_lat_lng ON public.products(latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_products_created     ON public.products(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_products_price       ON public.products(price);
CREATE INDEX IF NOT EXISTS idx_products_expires     ON public.products(expires_at);
CREATE INDEX IF NOT EXISTS idx_products_sold        ON public.products(moderation_status, created_at);

-- Users
CREATE INDEX IF NOT EXISTS idx_users_role           ON public.users(role);
CREATE INDEX IF NOT EXISTS idx_users_phone          ON public.users(phone_number);
CREATE INDEX IF NOT EXISTS idx_users_trust          ON public.users(trust_score DESC);
CREATE INDEX IF NOT EXISTS idx_users_country        ON public.users(country_code);

-- Chats & Messages
CREATE INDEX IF NOT EXISTS idx_chats_buyer          ON public.chats(buyer_id);
CREATE INDEX IF NOT EXISTS idx_chats_seller         ON public.chats(seller_id);
CREATE INDEX IF NOT EXISTS idx_chats_product        ON public.chats(product_id);
CREATE INDEX IF NOT EXISTS idx_chats_last_msg       ON public.chats(last_message_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_chat        ON public.messages(chat_id);
CREATE INDEX IF NOT EXISTS idx_messages_created     ON public.messages(created_at DESC);

-- Orders
CREATE INDEX IF NOT EXISTS idx_orders_buyer         ON public.orders(buyer_id);
CREATE INDEX IF NOT EXISTS idx_orders_seller        ON public.orders(seller_id);
CREATE INDEX IF NOT EXISTS idx_orders_status        ON public.orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_created       ON public.orders(created_at DESC);

-- Payments
CREATE INDEX IF NOT EXISTS idx_payments_order       ON public.payments(order_id);

-- Community Flags
CREATE INDEX IF NOT EXISTS idx_flags_product        ON public.community_flags(product_id);
CREATE INDEX IF NOT EXISTS idx_flags_status         ON public.community_flags(status);

-- Market Insights
CREATE INDEX IF NOT EXISTS idx_insights_area_cat    ON public.market_insights(area, category_id);
CREATE INDEX IF NOT EXISTS idx_insights_date        ON public.market_insights(record_date);

-- No-Show Reports
CREATE INDEX IF NOT EXISTS idx_noshow_reported      ON public.no_show_reports(reported_user_id);
CREATE INDEX IF NOT EXISTS idx_noshow_status        ON public.no_show_reports(status);

-- Safe Meetup Points
CREATE INDEX IF NOT EXISTS idx_meetup_area          ON public.safe_meetup_points(area, country_code);

-- ─── Row Level Security (RLS) ─────────────────────────────

ALTER TABLE public.users              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.disputes           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chats              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_flags    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.market_insights    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.offline_drafts     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.safe_meetup_points ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.no_show_reports    ENABLE ROW LEVEL SECURITY;

-- Public read policies
CREATE POLICY "Allow public read" ON public.users              FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.products           FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.categories         FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.orders             FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.payments           FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.disputes           FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.chats              FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.messages           FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.community_flags    FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.market_insights    FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.offline_drafts     FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.safe_meetup_points FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.no_show_reports    FOR SELECT USING (true);

-- Public insert/update policies (MVP: allow all authenticated operations)
CREATE POLICY "Allow insert" ON public.users              FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.users              FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.products           FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.products           FOR UPDATE USING (true);
CREATE POLICY "Allow delete" ON public.products           FOR DELETE USING (true);
CREATE POLICY "Allow insert" ON public.categories         FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.categories         FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.orders             FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.orders             FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.payments           FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.payments           FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.disputes           FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.disputes           FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.chats              FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.chats              FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.messages           FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.messages           FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.community_flags    FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.community_flags    FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.market_insights    FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.offline_drafts     FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.offline_drafts     FOR UPDATE USING (true);
CREATE POLICY "Allow delete" ON public.offline_drafts     FOR DELETE USING (true);
CREATE POLICY "Allow insert" ON public.safe_meetup_points FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.no_show_reports    FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.no_show_reports    FOR UPDATE USING (true);

-- ─── Seed data ────────────────────────────────────────────

-- Default categories with risk levels
INSERT INTO public.categories (name, description, sort_order, risk_level, risk_recommendation) VALUES
('Phones & Tablets', 'Smartphones, tablets, accessories', 1, 'high', 'Pickup + inspection recommended for phones above KES 20,000'),
('Furniture', 'Sofas, beds, tables, chairs', 2, 'medium', 'Delivery OK with photos'),
('Vehicles', 'Cars, motorcycles, bicycles', 3, 'high', 'In-person inspection only'),
('Electronics', 'TVs, laptops, audio, gaming', 4, 'high', 'Test before pickup for items above KES 30,000'),
('Fashion', 'Clothing, shoes, accessories', 5, 'low', 'Delivery fine'),
('Home & Garden', 'Decor, tools, kitchen', 6, 'medium', 'Delivery OK'),
('Health & Beauty', 'Skincare, makeup, wellness', 7, 'low', 'Delivery fine'),
('Sports & Outdoors', 'Equipment, wear, gear', 8, 'low', 'Delivery fine'),
('Books & Stationery', 'Books, office supplies', 9, 'low', 'Delivery fine'),
('Services', 'Freelance, repairs, consulting', 10, 'low', 'In-person or remote')
ON CONFLICT DO NOTHING;

-- Seed some safe meetup points (Lilongwe, Malawi example)
INSERT INTO public.safe_meetup_points (name, description, address, country_code, area, latitude, longitude, is_verified) VALUES
('Lilongwe Police Station', 'Safe public meetup point near police presence', 'City Centre, Lilongwe', 'MW', 'City Centre', -13.9833, 33.7833, true),
('Gateway Mall', 'Public shopping mall with security', 'Area 49, Lilongwe', 'MW', 'Area 49', -13.9899, 33.7745, true),
('Crossroads Complex', 'Busy shopping complex with CCTV', 'Area 25, Lilongwe', 'MW', 'Area 25', -13.9750, 33.7900, true)
ON CONFLICT DO NOTHING;