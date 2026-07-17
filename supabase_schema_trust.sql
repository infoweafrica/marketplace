-- ============================================================
-- WeAfrica Marketplace — Trust, Verification & Subscription System
-- Run after supabase_schema_admin.sql
-- ============================================================

-- ═══════════════════════════════════════════════════════════
-- A. Enhanced Subscription Plans
-- ═══════════════════════════════════════════════════════════
DROP TABLE IF EXISTS public.subscription_plans CASCADE;
CREATE TABLE public.subscription_plans (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name            TEXT NOT NULL,
  display_name    TEXT NOT NULL,
  description     TEXT DEFAULT '',
  plan_type       TEXT DEFAULT 'seller',  -- seller, vehicle_dealer, employer, buyer
  price_monthly   NUMERIC(12,2) DEFAULT 0,
  price_yearly    NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'MWK',
  billing_cycle   TEXT DEFAULT 'monthly',  -- monthly, yearly
  is_active       BOOLEAN DEFAULT TRUE,

  -- Trust & visibility
  badge_type      TEXT DEFAULT 'none',  -- none, verified, trusted, premium, dealer, employer
  priority_level  INTEGER DEFAULT 0,  -- higher = more visibility
  featured_visibility BOOLEAN DEFAULT FALSE,

  -- Feature flags
  instant_payouts BOOLEAN DEFAULT FALSE,
  priority_support BOOLEAN DEFAULT FALSE,
  analytics_enabled BOOLEAN DEFAULT FALSE,
  storefront_enabled BOOLEAN DEFAULT FALSE,

  -- Credits & discounts
  boost_credits   INTEGER DEFAULT 0,
  ad_discount_percent NUMERIC(5,2) DEFAULT 0,
  withdrawal_fee_discount_percent NUMERIC(5,2) DEFAULT 0,
  commission_discount_percent NUMERIC(5,2) DEFAULT 0,

  -- Vertical-specific tools
  vehicle_dealer_tools BOOLEAN DEFAULT FALSE,
  job_employer_tools BOOLEAN DEFAULT FALSE,

  -- Trust markers
  verified_badge  BOOLEAN DEFAULT FALSE,
  chat_priority   BOOLEAN DEFAULT FALSE,

  max_listings    INTEGER DEFAULT 10,
  sort_order      INTEGER DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

INSERT INTO public.subscription_plans (name, display_name, description, plan_type, price_monthly, price_yearly, currency, badge_type, priority_level, featured_visibility, instant_payouts, priority_support, analytics_enabled, storefront_enabled, boost_credits, ad_discount_percent, withdrawal_fee_discount_percent, commission_discount_percent, verified_badge, chat_priority, max_listings, sort_order) VALUES
('free_seller', 'Free Seller', 'Unlimited listings, standard visibility, basic support.', 'seller', 0, 0, 'MWK', 'none', 0, false, false, false, false, false, 0, 0, 0, 0, false, false, 999999, 1),
('pro_seller', 'Pro Seller', 'Verified badge, faster payouts, priority support, homepage boost, analytics.', 'seller', 15000, 150000, 'MWK', 'verified', 10, true, true, true, true, false, 5, 10, 50, 25, true, true, 999999, 2),
('business_plus', 'Business Plus', 'Storefront, premium visibility, instant payouts, advanced analytics, ad discounts.', 'seller', 50000, 500000, 'MWK', 'premium', 25, true, true, true, true, true, 20, 25, 100, 50, true, true, 999999, 3),
('vehicle_dealer_pro', 'Vehicle Dealer Pro', 'Dealership badge, bulk uploads, financing labels, inventory tools, featured vehicles.', 'vehicle_dealer', 100000, 1000000, 'MWK', 'dealer', 30, true, true, true, true, false, 50, 30, 100, 50, true, true, 999999, 4),
('employer_pro', 'Employer Pro', 'Verified employer badge, featured jobs, applicant dashboard, priority listing.', 'employer', 30000, 300000, 'MWK', 'employer', 20, true, false, true, true, false, 10, 15, 0, 0, true, true, 999999, 5)
ON CONFLICT DO NOTHING;

-- ═══════════════════════════════════════════════════════════
-- B. Subscription Features Engine
-- ═══════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.subscription_features (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  plan_id         TEXT REFERENCES public.subscription_plans(id) ON DELETE CASCADE,
  feature_key     TEXT NOT NULL,
  feature_value   TEXT DEFAULT 'true',
  enabled         BOOLEAN DEFAULT TRUE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed features for each plan
INSERT INTO public.subscription_features (plan_id, feature_key) VALUES
((SELECT id FROM public.subscription_plans WHERE name='free_seller'), 'unlimited_listings'),
((SELECT id FROM public.subscription_plans WHERE name='free_seller'), 'standard_support'),
((SELECT id FROM public.subscription_plans WHERE name='pro_seller'), 'verified_badge'),
((SELECT id FROM public.subscription_plans WHERE name='pro_seller'), 'instant_payouts'),
((SELECT id FROM public.subscription_plans WHERE name='pro_seller'), 'priority_support'),
((SELECT id FROM public.subscription_plans WHERE name='pro_seller'), 'featured_visibility'),
((SELECT id FROM public.subscription_plans WHERE name='pro_seller'), 'analytics'),
((SELECT id FROM public.subscription_plans WHERE name='business_plus'), 'storefront'),
((SELECT id FROM public.subscription_plans WHERE name='business_plus'), 'premium_visibility'),
((SELECT id FROM public.subscription_plans WHERE name='business_plus'), 'instant_payouts'),
((SELECT id FROM public.subscription_plans WHERE name='business_plus'), 'advanced_analytics'),
((SELECT id FROM public.subscription_plans WHERE name='vehicle_dealer_pro'), 'vehicle_dealer_tools'),
((SELECT id FROM public.subscription_plans WHERE name='vehicle_dealer_pro'), 'bulk_uploads'),
((SELECT id FROM public.subscription_plans WHERE name='vehicle_dealer_pro'), 'inventory_tools'),
((SELECT id FROM public.subscription_plans WHERE name='employer_pro'), 'job_employer_tools'),
((SELECT id FROM public.subscription_plans WHERE name='employer_pro'), 'featured_jobs'),
((SELECT id FROM public.subscription_plans WHERE name='employer_pro'), 'applicant_dashboard')
ON CONFLICT DO NOTHING;

-- ═══════════════════════════════════════════════════════════
-- C. Enhanced Subscriptions
-- ═══════════════════════════════════════════════════════════
DROP TABLE IF EXISTS public.subscriptions CASCADE;
CREATE TABLE public.subscriptions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id),
  plan_id         TEXT REFERENCES public.subscription_plans(id),
  plan_name       TEXT DEFAULT '',
  status          TEXT DEFAULT 'active',  -- active, cancelled, expired, pending_payment, trial
  country_code    TEXT DEFAULT 'MW',
  currency        TEXT DEFAULT 'MWK',
  amount_paid     NUMERIC(12,2) DEFAULT 0,
  billing_cycle   TEXT DEFAULT 'monthly',
  started_at      TIMESTAMPTZ DEFAULT NOW(),
  expires_at      TIMESTAMPTZ,
  renewal_at      TIMESTAMPTZ,
  auto_renew      BOOLEAN DEFAULT TRUE,
  payment_provider TEXT DEFAULT 'mobile_money',
  transaction_id  TEXT,
  cancelled_at    TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ═══════════════════════════════════════════════════════════
-- D. Seller Wallets
-- ═══════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.seller_wallets (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) UNIQUE,
  currency        TEXT DEFAULT 'MWK',
  available_balance NUMERIC(12,2) DEFAULT 0,
  pending_balance NUMERIC(12,2) DEFAULT 0,
  withdrawn_balance NUMERIC(12,2) DEFAULT 0,
  total_earned    NUMERIC(12,2) DEFAULT 0,
  last_payout_at  TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.wallet_transactions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  wallet_id       TEXT REFERENCES public.seller_wallets(id),
  user_id         TEXT REFERENCES public.users(id),
  transaction_type TEXT NOT NULL,  -- sale_income, commission_fee, withdrawal, refund, subscription_fee, promotion_fee, bonus, adjustment
  amount          NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'MWK',
  reference_id    TEXT,
  reference_type  TEXT,
  status          TEXT DEFAULT 'completed',
  description     TEXT DEFAULT '',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed wallets for existing sellers
INSERT INTO public.seller_wallets (user_id, currency, available_balance, total_earned)
SELECT id, currency_code, 0, 0 FROM public.users WHERE role = 'seller'
ON CONFLICT (user_id) DO NOTHING;

-- ═══════════════════════════════════════════════════════════
-- E. Identity Verifications
-- ═══════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.identity_verifications (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id),
  verification_type TEXT NOT NULL,  -- basic_identity, seller_verification, vehicle_dealer_verification, employer_verification, job_seeker_verification, business_verification
  government_id_type TEXT DEFAULT '',  -- national_id, passport, drivers_license
  government_id_number TEXT DEFAULT '',
  government_id_front_url TEXT,
  government_id_back_url TEXT,
  selfie_photo_url TEXT,
  live_face_video_url TEXT,
  face_match_score NUMERIC(5,2),
  liveness_score  NUMERIC(5,2),
  verification_status TEXT DEFAULT 'pending',  -- pending, under_review, verified, rejected, expired
  review_notes    TEXT,
  verified_by     TEXT,
  verified_at     TIMESTAMPTZ,
  rejection_reason TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ═══════════════════════════════════════════════════════════
-- F. Vehicle Verifications
-- ═══════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.vehicle_verifications (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  vehicle_id      TEXT REFERENCES public.vehicles(id),
  owner_id        TEXT REFERENCES public.users(id),
  registration_document_url TEXT,
  insurance_document_url TEXT,
  number_plate    TEXT,
  vin_number      TEXT,
  inspection_status TEXT DEFAULT 'pending',  -- pending, inspected, verified, failed
  verified_by     TEXT,
  verified_at     TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ═══════════════════════════════════════════════════════════
-- G. Fraud Reports
-- ═══════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.fraud_reports (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  reported_user_id TEXT REFERENCES public.users(id),
  reported_by     TEXT REFERENCES public.users(id),
  report_type     TEXT DEFAULT 'scam',  -- scam, fake_listing, no_show, stolen_goods, fake_identity, payment_fraud, other
  reason          TEXT DEFAULT '',
  description     TEXT DEFAULT '',
  evidence_urls   JSONB DEFAULT '[]'::JSONB,
  severity        TEXT DEFAULT 'medium',  -- low, medium, high, critical
  status          TEXT DEFAULT 'pending',  -- pending, investigating, confirmed, dismissed, appealed
  reviewed_by     TEXT,
  reviewed_at     TIMESTAMPTZ,
  resolution      TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ═══════════════════════════════════════════════════════════
-- H. Trust Score Updates to Users
-- ═══════════════════════════════════════════════════════════
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS trust_level TEXT DEFAULT 'bronze';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS buyer_rating NUMERIC(3,2) DEFAULT 5.0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS fraud_reports_count INTEGER DEFAULT 0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS no_show_count INTEGER DEFAULT 0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS delivery_success_rate NUMERIC(5,2) DEFAULT 100;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS response_rate NUMERIC(5,2) DEFAULT 100;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS account_age_days INTEGER DEFAULT 0;

-- ═══════════════════════════════════════════════════════════
-- I. Seed Identity Verifications
-- ═══════════════════════════════════════════════════════════
INSERT INTO public.identity_verifications (id, user_id, verification_type, government_id_type, verification_status, face_match_score, liveness_score, created_at) VALUES
('idv-01', 'seller-mw-01', 'seller_verification', 'national_id', 'verified', 95.5, 92.0, NOW() - INTERVAL '30 days'),
('idv-02', 'seller-mw-02', 'seller_verification', 'national_id', 'verified', 98.2, 88.5, NOW() - INTERVAL '20 days'),
('idv-03', 'seller-mw-03', 'seller_verification', 'national_id', 'pending', NULL, NULL, NOW() - INTERVAL '5 days'),
('idv-04', 'seller-mw-01', 'vehicle_dealer_verification', 'drivers_license', 'under_review', 90.0, 85.0, NOW() - INTERVAL '3 days')
ON CONFLICT (id) DO NOTHING;

-- Seed fraud reports
INSERT INTO public.fraud_reports (id, reported_user_id, reported_by, report_type, reason, description, severity, status) VALUES
('fraud-01', 'seller-mw-03', NULL, 'scam', 'Seller did not deliver product after payment', 'Buyer paid MWK 45,000 for electronics that were never delivered. Seller stopped responding.', 'high', 'investigating'),
('fraud-02', 'seller-mw-02', NULL, 'fake_listing', 'Product photos stolen from another website', 'Samsung Galaxy images found on competing platform with different seller name.', 'medium', 'pending'),
('fraud-03', 'seller-mw-01', NULL, 'no_show', 'Buyer did not show up for pickup twice', 'Wasted 2 hours waiting. Traveled from Mzuzu to Lilongwe.', 'low', 'confirmed')
ON CONFLICT (id) DO NOTHING;

-- ═══════════════════════════════════════════════════════════
-- J. Indexes
-- ═══════════════════════════════════════════════════════════
CREATE INDEX IF NOT EXISTS idx_subplans_type ON public.subscription_plans(plan_type);
CREATE INDEX IF NOT EXISTS idx_subplans_active ON public.subscription_plans(is_active);
CREATE INDEX IF NOT EXISTS idx_subfeat_plan ON public.subscription_features(plan_id);
CREATE INDEX IF NOT EXISTS idx_sub_user ON public.subscriptions(user_id);
CREATE INDEX IF NOT EXISTS idx_sub_status ON public.subscriptions(status);
CREATE INDEX IF NOT EXISTS idx_sub_expires ON public.subscriptions(expires_at);
CREATE INDEX IF NOT EXISTS idx_wallet_user ON public.seller_wallets(user_id);
CREATE INDEX IF NOT EXISTS idx_wtx_user ON public.wallet_transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_wtx_type ON public.wallet_transactions(transaction_type);
CREATE INDEX IF NOT EXISTS idx_idv_user ON public.identity_verifications(user_id);
CREATE INDEX IF NOT EXISTS idx_idv_status ON public.identity_verifications(verification_status);
CREATE INDEX IF NOT EXISTS idx_idv_type ON public.identity_verifications(verification_type);
CREATE INDEX IF NOT EXISTS idx_vveh_vehicle ON public.vehicle_verifications(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_vveh_status ON public.vehicle_verifications(inspection_status);
CREATE INDEX IF NOT EXISTS idx_fraud_reported ON public.fraud_reports(reported_user_id);
CREATE INDEX IF NOT EXISTS idx_fraud_status ON public.fraud_reports(status);
CREATE INDEX IF NOT EXISTS idx_fraud_severity ON public.fraud_reports(severity);
CREATE INDEX IF NOT EXISTS idx_users_trust_level ON public.users(trust_level);

-- ═══════════════════════════════════════════════════════════
-- K. RLS Policies
-- ═══════════════════════════════════════════════════════════
ALTER TABLE public.subscription_plans     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_features  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_wallets         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wallet_transactions    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.identity_verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_verifications  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fraud_reports          ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read" ON public.subscription_plans     FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.subscription_features  FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.subscriptions          FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.seller_wallets         FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.wallet_transactions    FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.identity_verifications FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.vehicle_verifications  FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.fraud_reports          FOR SELECT USING (true);

CREATE POLICY "Allow insert" ON public.subscription_plans     FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.subscription_plans     FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.subscription_features  FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.subscriptions          FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.subscriptions          FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.seller_wallets         FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.seller_wallets         FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.wallet_transactions    FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.identity_verifications FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.identity_verifications FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.vehicle_verifications  FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.vehicle_verifications  FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.fraud_reports          FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.fraud_reports          FOR UPDATE USING (true);

-- ═══════════════════════════════════════════════════════════
-- L. Function: Get subscription analytics
-- ═══════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION public.get_subscription_analytics(p_country_code TEXT DEFAULT NULL)
RETURNS JSONB AS $$
DECLARE
  result JSONB;
  v_mrr NUMERIC := 0;
  v_arr NUMERIC := 0;
  v_active_subs INTEGER := 0;
  v_cancelled_subs INTEGER := 0;
  v_trial_subs INTEGER := 0;
  v_top_plan TEXT;
BEGIN
  SELECT COALESCE(SUM(amount_paid), 0) INTO v_mrr FROM public.subscriptions WHERE status = 'active' AND billing_cycle = 'monthly' AND (p_country_code IS NULL OR country_code = p_country_code);
  SELECT COALESCE(SUM(amount_paid), 0) INTO v_arr FROM public.subscriptions WHERE status = 'active' AND billing_cycle = 'yearly' AND (p_country_code IS NULL OR country_code = p_country_code);
  SELECT COUNT(*) INTO v_active_subs FROM public.subscriptions WHERE status = 'active';
  SELECT COUNT(*) INTO v_cancelled_subs FROM public.subscriptions WHERE status = 'cancelled';
  SELECT COUNT(*) INTO v_trial_subs FROM public.subscriptions WHERE status = 'trial';
  SELECT plan_name INTO v_top_plan FROM public.subscriptions WHERE status = 'active' GROUP BY plan_name ORDER BY COUNT(*) DESC LIMIT 1;

  result := jsonb_build_object(
    'mrr', v_mrr, 'arr', v_arr, 'active_subscriptions', v_active_subs,
    'cancelled_subscriptions', v_cancelled_subs, 'trial_subscriptions', v_trial_subs,
    'top_plan', COALESCE(v_top_plan, 'N/A')
  );
  RETURN result;
END;
$$ LANGUAGE plpgsql;