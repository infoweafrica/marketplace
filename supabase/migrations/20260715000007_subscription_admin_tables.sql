-- subscription_plans/subscriptions were designed against
-- supabase_schema_trust.sql (never applied). Confirmed via grep that these
-- are admin-panel-only (admin_repository_impl.dart getSubscriptions/
-- createSubscription/updateSubscriptionPlan/renewSubscription/
-- cancelSubscription/getSubscriptionPlansEnhanced/getSubscriptionAnalytics)
-- — the actual client-facing "buy premium" purchase flow uses the separate,
-- already-live merchant_subscriptions table
-- (lib/.../boost/data/monetization_repository.dart), not these. So these two
-- are scoped down from the original reference file to admin-managed records
-- only; subscription_features (zero lib/ references) is intentionally not
-- created here.
CREATE TABLE IF NOT EXISTS public.subscription_plans (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name            TEXT NOT NULL UNIQUE,
  display_name    TEXT NOT NULL,
  description     TEXT DEFAULT '',
  plan_type       TEXT DEFAULT 'seller',
  price_monthly   NUMERIC(12,2) DEFAULT 0,
  price_yearly    NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'MWK',
  billing_cycle   TEXT DEFAULT 'monthly',
  is_active       BOOLEAN DEFAULT TRUE,
  badge_type      TEXT DEFAULT 'none',
  priority_level  INTEGER DEFAULT 0,
  featured_visibility BOOLEAN DEFAULT FALSE,
  instant_payouts BOOLEAN DEFAULT FALSE,
  priority_support BOOLEAN DEFAULT FALSE,
  analytics_enabled BOOLEAN DEFAULT FALSE,
  storefront_enabled BOOLEAN DEFAULT FALSE,
  boost_credits   INTEGER DEFAULT 0,
  ad_discount_percent NUMERIC(5,2) DEFAULT 0,
  withdrawal_fee_discount_percent NUMERIC(5,2) DEFAULT 0,
  commission_discount_percent NUMERIC(5,2) DEFAULT 0,
  vehicle_dealer_tools BOOLEAN DEFAULT FALSE,
  job_employer_tools BOOLEAN DEFAULT FALSE,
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
ON CONFLICT (name) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.subscriptions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id),
  plan_id         TEXT REFERENCES public.subscription_plans(id),
  plan_name       TEXT DEFAULT '',
  status          TEXT DEFAULT 'active',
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

CREATE INDEX IF NOT EXISTS idx_subplans_type ON public.subscription_plans(plan_type);
CREATE INDEX IF NOT EXISTS idx_subplans_active ON public.subscription_plans(is_active);
CREATE INDEX IF NOT EXISTS idx_sub_user ON public.subscriptions(user_id);
CREATE INDEX IF NOT EXISTS idx_sub_status ON public.subscriptions(status);
CREATE INDEX IF NOT EXISTS idx_sub_expires ON public.subscriptions(expires_at);

ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;

-- Pricing tiers are public reference data everyone needs to see; only admin
-- manages them (no client-side write path exists).
DROP POLICY IF EXISTS "subscription_plans_public_read" ON public.subscription_plans;
CREATE POLICY "subscription_plans_public_read" ON public.subscription_plans FOR SELECT TO authenticated, anon USING (true);
DROP POLICY IF EXISTS "subscription_plans_admin_write" ON public.subscription_plans;
CREATE POLICY "subscription_plans_admin_write" ON public.subscription_plans FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Admin-managed subscription records; owner gets read-only visibility into
-- their own in case a "my subscription" screen ever needs it, matching
-- financial_ledger's shape (all real writes are admin-only, per
-- admin_repository_impl.dart being the only writer confirmed in lib/).
DROP POLICY IF EXISTS "subscriptions_owner_read" ON public.subscriptions;
CREATE POLICY "subscriptions_owner_read" ON public.subscriptions FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
DROP POLICY IF EXISTS "subscriptions_admin_write" ON public.subscriptions;
CREATE POLICY "subscriptions_admin_write" ON public.subscriptions FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Backs admin_repository_impl.dart's getSubscriptionAnalytics() (calls this
-- via RPC). Not SECURITY DEFINER, so it runs under the caller's own RLS —
-- fine here since only admin calls it in practice and the numbers it
-- aggregates are already admin-visible via subscriptions_admin_write's
-- is_admin() USING clause.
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
