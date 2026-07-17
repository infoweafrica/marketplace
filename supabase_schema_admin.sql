-- ============================================================
-- WeAfrica Marketplace — Admin & Growth Schema
-- Run in Supabase SQL Editor AFTER supabase_schema.sql
-- ============================================================

-- ─── 1. Advertisements ────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.advertisements (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  title           TEXT NOT NULL,
  image_url       TEXT,
  target_url      TEXT,
  advertiser_name TEXT DEFAULT '',
  placement       TEXT DEFAULT 'home_banner',  -- home_banner, category_banner, search_banner, sponsored_product, splash_ad, video_ad
  country_code    TEXT DEFAULT 'KE',
  category_id     TEXT REFERENCES public.categories(id),
  start_date      DATE DEFAULT CURRENT_DATE,
  end_date        DATE,
  budget          NUMERIC(12,2) DEFAULT 0,
  daily_budget    NUMERIC(12,2) DEFAULT 0,
  cost_per_click  NUMERIC(12,2) DEFAULT 0,
  clicks          INTEGER DEFAULT 0,
  impressions     INTEGER DEFAULT 0,
  status          TEXT DEFAULT 'pending',  -- pending, active, paused, expired, rejected
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 2. Product Promotions / Boosted Listings ─────────────
CREATE TABLE IF NOT EXISTS public.product_promotions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  product_id      TEXT,
  seller_id       TEXT REFERENCES public.users(id),
  promotion_type  TEXT DEFAULT 'homepage_featured',  -- homepage_featured, category_top, urgent_boost, search_boost, city_boost
  amount_paid     NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  payment_ref     TEXT,
  start_at        TIMESTAMPTZ DEFAULT NOW(),
  end_at          TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '7 days'),
  priority_score  INTEGER DEFAULT 100,
  status          TEXT DEFAULT 'active',  -- active, expired, cancelled
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 3. Seller Verification fields (alter users) ─────────
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS is_verified_seller BOOLEAN DEFAULT FALSE;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS verified_badge TEXT DEFAULT NULL;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS verified_at TIMESTAMPTZ;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS verification_level TEXT DEFAULT 'none';  -- none, basic, verified, premium
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS kyc_status TEXT DEFAULT 'unverified';  -- unverified, pending, verified, rejected
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS national_id_url TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_certificate_url TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_name TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_address TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS suspended BOOLEAN DEFAULT FALSE;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS suspended_reason TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS suspended_at TIMESTAMPTZ;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS max_listings INTEGER DEFAULT 10;

-- ─── 3b. Supported Countries ──────────────────────────────
CREATE TABLE IF NOT EXISTS public.countries (
  code            TEXT PRIMARY KEY,
  name            TEXT NOT NULL,
  currency_code   TEXT DEFAULT 'KES',
  currency_name   TEXT DEFAULT '',
  phone_code      TEXT DEFAULT '+254',
  is_active       BOOLEAN DEFAULT TRUE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

INSERT INTO public.countries (code, name, currency_code, currency_name, phone_code) VALUES
('KE', 'Kenya', 'KES', 'Kenyan Shilling', '+254'),
('MW', 'Malawi', 'MWK', 'Malawian Kwacha', '+265'),
('UG', 'Uganda', 'UGX', 'Ugandan Shilling', '+256'),
('TZ', 'Tanzania', 'TZS', 'Tanzanian Shilling', '+255'),
('RW', 'Rwanda', 'RWF', 'Rwandan Franc', '+250'),
('ET', 'Ethiopia', 'ETB', 'Ethiopian Birr', '+251'),
('GH', 'Ghana', 'GHS', 'Ghanaian Cedi', '+233'),
('NG', 'Nigeria', 'NGN', 'Nigerian Naira', '+234'),
('ZA', 'South Africa', 'ZAR', 'South African Rand', '+27'),
('ZM', 'Zambia', 'ZMW', 'Zambian Kwacha', '+260')
ON CONFLICT (code) DO NOTHING;

-- ─── 4. Analytics Events ──────────────────────────────────
CREATE TABLE IF NOT EXISTS public.analytics_events (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  event_type      TEXT NOT NULL,  -- product_view, search, click, share, chat_started, add_to_cart, purchase, signup, listing_created
  user_id         TEXT,
  country_code    TEXT DEFAULT 'KE',
  product_id      TEXT,
  category_id     TEXT,
  metadata        JSONB DEFAULT '{}'::JSONB,
  session_id      TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 5. Moderation Queue ──────────────────────────────────
CREATE TABLE IF NOT EXISTS public.moderation_queue (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  target_type     TEXT NOT NULL,  -- product, user, job_post, review, message
  target_id       TEXT NOT NULL,
  reported_by     TEXT REFERENCES public.users(id),
  reason          TEXT NOT NULL,  -- fake_scam, offensive, stolen_image, prohibited, spam, duplicate, wrong_category, suspicious_price, suspicious_user
  description     TEXT,
  evidence_urls   JSONB DEFAULT '[]'::JSONB,
  status          TEXT DEFAULT 'pending',  -- pending, approved, rejected, shadowbanned
  moderator_notes TEXT,
  resolved_by     TEXT,
  resolved_at     TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 6. Drivers & Delivery ────────────────────────────────
CREATE TABLE IF NOT EXISTS public.drivers (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id),
  name            TEXT NOT NULL,
  phone_number    TEXT,
  email           TEXT,
  vehicle_type    TEXT DEFAULT 'motorcycle',  -- motorcycle, car, van, truck, bicycle, walking
  vehicle_plate   TEXT,
  license_number  TEXT,
  profile_photo   TEXT,
  is_active       BOOLEAN DEFAULT FALSE,
  is_online       BOOLEAN DEFAULT FALSE,
  current_lat     NUMERIC(10,7),
  current_lng     NUMERIC(10,7),
  rating          NUMERIC(3,2) DEFAULT 5.0,
  total_deliveries INTEGER DEFAULT 0,
  successful_deliveries INTEGER DEFAULT 0,
  failed_deliveries INTEGER DEFAULT 0,
  country_code    TEXT DEFAULT 'KE',
  city            TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.deliveries (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  order_id        TEXT REFERENCES public.orders(id),
  driver_id       TEXT REFERENCES public.drivers(id),
  pickup_address  TEXT,
  delivery_address TEXT,
  pickup_lat      NUMERIC(10,7),
  pickup_lng      NUMERIC(10,7),
  delivery_lat    NUMERIC(10,7),
  delivery_lng    NUMERIC(10,7),
  status          TEXT DEFAULT 'pending',  -- pending, accepted, picking_up, in_transit, delivered, cancelled, failed
  pickup_at       TIMESTAMPTZ,
  delivered_at    TIMESTAMPTZ,
  delivery_fee    NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  distance_km     NUMERIC(8,2),
  estimated_minutes INTEGER,
  driver_notes    TEXT,
  customer_rating INTEGER,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.driver_locations (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  driver_id       TEXT REFERENCES public.drivers(id),
  latitude        NUMERIC(10,7) NOT NULL,
  longitude       NUMERIC(10,7) NOT NULL,
  speed           NUMERIC(6,2),
  heading         NUMERIC(6,2),
  recorded_at     TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 7. Subscriptions ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.subscription_plans (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name            TEXT NOT NULL,  -- basic_seller, pro_seller, premium_shop, featured_business
  display_name    TEXT NOT NULL,
  description     TEXT DEFAULT '',
  price_monthly   NUMERIC(12,2) DEFAULT 0,
  price_yearly    NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  max_listings    INTEGER DEFAULT 10,
  commission_rate NUMERIC(5,2) DEFAULT 10,  -- percentage
  features        JSONB DEFAULT '[]'::JSONB,
  is_active       BOOLEAN DEFAULT TRUE,
  sort_order      INTEGER DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.subscriptions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id),
  plan_id         TEXT REFERENCES public.subscription_plans(id),
  plan_name       TEXT DEFAULT '',
  status          TEXT DEFAULT 'active',  -- active, cancelled, expired, pending_payment
  billing_cycle   TEXT DEFAULT 'monthly',  -- monthly, yearly
  start_date      TIMESTAMPTZ DEFAULT NOW(),
  end_date        TIMESTAMPTZ,
  auto_renew      BOOLEAN DEFAULT TRUE,
  payment_ref     TEXT,
  amount_paid     NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Subscription plans now seeded by supabase_schema_trust.sql (enhanced schema)

-- ─── 8. Admin Notifications ───────────────────────────────
-- (Reuses public.notifications table from supabase_schema_notifications.sql)
-- Admin can create notifications with user_id IS NULL for global/announcement type

-- ─── 9. Coupons ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.coupons (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  code            TEXT NOT NULL UNIQUE,
  description     TEXT DEFAULT '',
  discount_type   TEXT DEFAULT 'percentage',  -- percentage, fixed_amount, free_delivery
  discount_value  NUMERIC(12,2) DEFAULT 0,
  min_order_amount NUMERIC(12,2) DEFAULT 0,
  max_discount    NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  usage_limit     INTEGER DEFAULT 100,
  usage_count     INTEGER DEFAULT 0,
  per_user_limit  INTEGER DEFAULT 1,
  country_codes   JSONB DEFAULT '[]'::JSONB,
  category_ids    JSONB DEFAULT '[]'::JSONB,
  is_active       BOOLEAN DEFAULT TRUE,
  start_date      TIMESTAMPTZ DEFAULT NOW(),
  end_date        TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '30 days'),
  created_by      TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.coupon_redemptions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  coupon_id       TEXT REFERENCES public.coupons(id),
  coupon_code     TEXT NOT NULL,
  user_id         TEXT REFERENCES public.users(id),
  order_id        TEXT REFERENCES public.orders(id),
  discount_amount NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed some launch coupons
INSERT INTO public.coupons (code, description, discount_type, discount_value, min_order_amount, usage_limit, per_user_limit, country_codes, is_active, start_date, end_date) VALUES
('WELCOME50', '50% off first purchase up to KES 500', 'percentage', 50, 100, 500, 1, '["KE","MW"]'::JSONB, true, NOW(), NOW() + INTERVAL '90 days'),
('FREEDELIVERY', 'Free delivery on orders above KES 2000', 'free_delivery', 100, 2000, 200, 1, '["KE","MW"]'::JSONB, true, NOW(), NOW() + INTERVAL '60 days'),
('MALAWI2026', 'Flat KES 300 off in Malawi', 'fixed_amount', 300, 500, 100, 1, '["MW"]'::JSONB, true, NOW(), NOW() + INTERVAL '30 days')
ON CONFLICT DO NOTHING;

-- ─── 10. Platform Revenue ──────────────────────────────────
CREATE TABLE IF NOT EXISTS public.platform_revenue (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  order_id        TEXT REFERENCES public.orders(id),
  transaction_id  TEXT,
  user_id         TEXT REFERENCES public.users(id),
  revenue_type    TEXT DEFAULT 'commission',  -- commission, subscription, promotion, advertisement, delivery_fee, penalty
  amount          NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  description     TEXT DEFAULT '',
  country_code    TEXT DEFAULT 'KE',
  status          TEXT DEFAULT 'pending',  -- pending, settled, refunded, held
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.seller_payouts (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id),
  amount          NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  payout_method   TEXT DEFAULT 'mobile_money',  -- mobile_money, bank_transfer, wallet
  payout_details  JSONB DEFAULT '{}'::JSONB,
  status          TEXT DEFAULT 'pending',  -- pending, processing, completed, failed
  reference       TEXT,
  processed_at    TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.withdrawals (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id),
  amount          NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  fee             NUMERIC(12,2) DEFAULT 0,
  net_amount      NUMERIC(12,2) DEFAULT 0,
  method          TEXT DEFAULT 'mobile_money',
  recipient_phone TEXT,
  bank_name       TEXT,
  bank_account    TEXT,
  status          TEXT DEFAULT 'pending',  -- pending, processing, completed, failed, rejected
  processed_by    TEXT,
  notes           TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.commissions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  country_code    TEXT DEFAULT 'KE',
  category_id     TEXT REFERENCES public.categories(id),
  buyer_rate      NUMERIC(5,2) DEFAULT 5,  -- percentage buyer pays
  seller_rate     NUMERIC(5,2) DEFAULT 5,  -- percentage seller pays
  min_charge      NUMERIC(12,2) DEFAULT 0,
  max_charge      NUMERIC(12,2) DEFAULT 999999,
  is_active       BOOLEAN DEFAULT TRUE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed default commission rates by country
INSERT INTO public.commissions (country_code, buyer_rate, seller_rate, min_charge) VALUES
('KE', 5, 5, 50),
('MW', 3, 3, 100),
('UG', 5, 5, 500),
('TZ', 5, 5, 500),
('RW', 5, 5, 200)
ON CONFLICT DO NOTHING;

-- ─── Indexes ──────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_ads_placement   ON public.advertisements(placement);
CREATE INDEX IF NOT EXISTS idx_ads_status      ON public.advertisements(status);
CREATE INDEX IF NOT EXISTS idx_ads_country     ON public.advertisements(country_code);

CREATE INDEX IF NOT EXISTS idx_promo_product   ON public.product_promotions(product_id);
CREATE INDEX IF NOT EXISTS idx_promo_seller    ON public.product_promotions(seller_id);
CREATE INDEX IF NOT EXISTS idx_promo_status    ON public.product_promotions(status);

CREATE INDEX IF NOT EXISTS idx_analytics_type  ON public.analytics_events(event_type);
CREATE INDEX IF NOT EXISTS idx_analytics_date  ON public.analytics_events(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_analytics_country ON public.analytics_events(country_code);

CREATE INDEX IF NOT EXISTS idx_mod_target      ON public.moderation_queue(target_type, target_id);
CREATE INDEX IF NOT EXISTS idx_mod_status      ON public.moderation_queue(status);

CREATE INDEX IF NOT EXISTS idx_driver_user     ON public.drivers(user_id);
CREATE INDEX IF NOT EXISTS idx_driver_online   ON public.drivers(is_online);

CREATE INDEX IF NOT EXISTS idx_delivery_order  ON public.deliveries(order_id);
CREATE INDEX IF NOT EXISTS idx_delivery_driver ON public.deliveries(driver_id);
CREATE INDEX IF NOT EXISTS idx_delivery_status ON public.deliveries(status);

CREATE INDEX IF NOT EXISTS idx_locations_driver ON public.driver_locations(driver_id, recorded_at DESC);

CREATE INDEX IF NOT EXISTS idx_sub_user        ON public.subscriptions(user_id);
CREATE INDEX IF NOT EXISTS idx_sub_status      ON public.subscriptions(status);

CREATE INDEX IF NOT EXISTS idx_coupons_code    ON public.coupons(code);
CREATE INDEX IF NOT EXISTS idx_coupons_active  ON public.coupons(is_active);

CREATE INDEX IF NOT EXISTS idx_redemptions_user ON public.coupon_redemptions(user_id);
CREATE INDEX IF NOT EXISTS idx_redemptions_coupon ON public.coupon_redemptions(coupon_id);

CREATE INDEX IF NOT EXISTS idx_revenue_date    ON public.platform_revenue(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_revenue_type    ON public.platform_revenue(revenue_type);

CREATE INDEX IF NOT EXISTS idx_payouts_seller  ON public.seller_payouts(seller_id);
CREATE INDEX IF NOT EXISTS idx_payouts_status  ON public.seller_payouts(status);

CREATE INDEX IF NOT EXISTS idx_withdrawals_user ON public.withdrawals(user_id);
CREATE INDEX IF NOT EXISTS idx_withdrawals_status ON public.withdrawals(status);

CREATE INDEX IF NOT EXISTS idx_commissions_country ON public.commissions(country_code);

-- ─── RLS Policies ────────────────────────────────────────
ALTER TABLE public.advertisements         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_promotions     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.analytics_events       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.moderation_queue       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.drivers                ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.deliveries             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.driver_locations       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_plans     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coupons                ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coupon_redemptions     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.platform_revenue       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_payouts         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.withdrawals            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.commissions            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.countries              ENABLE ROW LEVEL SECURITY;

-- Public read
CREATE POLICY "Allow public read" ON public.advertisements         FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.product_promotions     FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.analytics_events       FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.moderation_queue       FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.drivers                FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.deliveries             FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.driver_locations       FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.subscription_plans     FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.subscriptions          FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.coupons                FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.coupon_redemptions     FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.platform_revenue       FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.seller_payouts         FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.withdrawals            FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.commissions            FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.countries              FOR SELECT USING (true);

-- MVP: Allow all insert/update
CREATE POLICY "Allow insert" ON public.advertisements         FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.advertisements         FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.product_promotions     FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.product_promotions     FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.analytics_events       FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.moderation_queue       FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.moderation_queue       FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.drivers                FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.drivers                FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.deliveries             FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.deliveries             FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.driver_locations       FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.subscription_plans     FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.subscription_plans     FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.subscriptions          FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.subscriptions          FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.coupons                FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.coupons                FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.coupon_redemptions     FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.platform_revenue       FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.platform_revenue       FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.seller_payouts         FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.seller_payouts         FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.withdrawals            FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.withdrawals            FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.commissions            FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.commissions            FOR UPDATE USING (true);

-- ─── View: Admin Dashboard Summary ────────────────────────
CREATE OR REPLACE VIEW public.admin_dashboard_summary AS
SELECT
  (SELECT COUNT(*) FROM public.users WHERE role != 'admin') AS total_users,
  (SELECT COUNT(*) FROM public.users WHERE role = 'seller') AS total_sellers,
  (SELECT COUNT(*) FROM public.users WHERE role = 'buyer') AS total_buyers,
  (SELECT COUNT(*) FROM public.users WHERE suspended = true) AS suspended_users,
  (SELECT COUNT(*) FROM public.products) AS total_products,
  (SELECT COUNT(*) FROM public.products WHERE is_available = true) AS active_products,
  (SELECT COUNT(*) FROM public.products WHERE moderation_status = 'pending') AS pending_products,
  (SELECT COUNT(*) FROM public.orders) AS total_orders,
  (SELECT COUNT(*) FROM public.orders WHERE status = 'pending') AS pending_orders,
  (SELECT COUNT(*) FROM public.orders WHERE status = 'delivered') AS completed_orders,
  (SELECT COUNT(*) FROM public.orders WHERE payment_status = 'failed') AS failed_payments,
  (SELECT COALESCE(SUM(total_amount), 0) FROM public.orders WHERE status = 'delivered') AS total_gmv,
  (SELECT COUNT(*) FROM public.moderation_queue WHERE status = 'pending') AS pending_moderation,
  (SELECT COUNT(*) FROM public.drivers WHERE is_active = true) AS active_drivers,
  (SELECT COUNT(*) FROM public.deliveries WHERE status IN ('pending','in_transit')) AS active_deliveries,
  (SELECT COALESCE(SUM(amount), 0) FROM public.platform_revenue WHERE status = 'settled') AS total_revenue,
  (SELECT COUNT(*) FROM public.product_promotions WHERE status = 'active') AS active_promotions,
  (SELECT COUNT(*) FROM public.advertisements WHERE status = 'active') AS active_ads,
  (SELECT COUNT(*) FROM public.subscriptions WHERE status = 'active') AS active_subscriptions;

-- ─── Function: Get daily analytics ────────────────────────
CREATE OR REPLACE FUNCTION public.get_daily_analytics(
  p_country_code TEXT DEFAULT NULL,
  p_days INTEGER DEFAULT 7
)
RETURNS TABLE (
  event_date DATE,
  event_type TEXT,
  event_count BIGINT
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    date_trunc('day', created_at)::DATE AS event_date,
    ae.event_type,
    COUNT(*)::BIGINT AS event_count
  FROM public.analytics_events ae
  WHERE created_at >= (NOW() - (p_days || ' days')::INTERVAL)
    AND (p_country_code IS NULL OR ae.country_code = p_country_code)
  GROUP BY event_date, event_type
  ORDER BY event_date DESC, event_type;
END;
$$ LANGUAGE plpgsql;