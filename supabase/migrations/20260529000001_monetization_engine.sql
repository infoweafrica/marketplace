-- ============================================================
-- WeAfrica Marketplace — Monetization Engine & Full Spec Alignment
-- Run in Supabase SQL Editor
-- Aligns database with Master Product Specification v5
-- ============================================================

-- Enable UUID generation
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ====================================================================================
-- 1. CUSTOM ENUMS (Match Spec Exactly)
-- ====================================================================================
DO $$ BEGIN
    CREATE TYPE user_tier_enum AS ENUM ('individual', 'merchant', 'corporate');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE verification_status_enum AS ENUM ('unverified', 'pending_review', 'verified_nid', 'banned');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE hub_category_enum AS ENUM ('vehicles', 'spare_parts', 'jobs', 'property', 'general_retail');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE premium_tier_enum AS ENUM ('none', 'spotlight', 'urgent', 'bump_up');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE moderation_enum AS ENUM ('pending_ai', 'active', 'flagged_scam', 'archived_expired');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE payload_type_enum AS ENUM ('text', 'voice_clip', 'landmark_pin');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE gateway_enum AS ENUM ('malipo', 'elipa_mw');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE tx_status_enum AS ENUM ('initiated', 'completed', 'failed');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE purchase_enum AS ENUM ('spotlight_ad', 'urgent_tag', 'bump_up_pack', 'silver_sub', 'gold_sub');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
    CREATE TYPE merchant_subscription_tier_enum AS ENUM ('free', 'silver', 'gold');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- ====================================================================================
-- 2. ALTER EXISTING USERS TABLE (Add Spec Columns)
-- ====================================================================================

-- Add account_tier if not exists
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS account_tier user_tier_enum DEFAULT 'individual' NOT NULL;

-- Add verification_status if not exists
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS verification_status verification_status_enum DEFAULT 'unverified' NOT NULL;

-- Add national_id_hash (SHA-256) if not exists
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS national_id_hash VARCHAR(64) UNIQUE DEFAULT NULL;

-- Add fcm_push_token if not exists
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS fcm_push_token TEXT DEFAULT NULL;

-- Add updated_at trigger tracking
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP;

-- Add merchant subscription fields
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS merchant_subscription_tier merchant_subscription_tier_enum DEFAULT 'free' NOT NULL;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS merchant_subscription_expires_at TIMESTAMP WITH TIME ZONE DEFAULT NULL;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS max_active_listings INTEGER DEFAULT 15 NOT NULL; -- Free tier default

-- Create indexes matching spec
CREATE INDEX IF NOT EXISTS idx_users_phone ON public.users(phone_number);
CREATE INDEX IF NOT EXISTS idx_users_verification ON public.users(verification_status);
CREATE INDEX IF NOT EXISTS idx_users_merchant_tier ON public.users(merchant_subscription_tier);

-- ====================================================================================
-- 3. ALTER EXISTING PRODUCTS/LISTINGS TABLE (Add Premium & VAT Columns)
-- ====================================================================================

-- Add premium fields to products table
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS premium_status premium_tier_enum DEFAULT 'none' NOT NULL;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS premium_expires_at TIMESTAMP WITH TIME ZONE DEFAULT NULL;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS moderation_status moderation_enum DEFAULT 'pending_ai' NOT NULL;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS vat_collected_mwk DECIMAL(15, 2) DEFAULT 0.00 NOT NULL;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS district VARCHAR(50) DEFAULT 'Lilongwe' NOT NULL;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS landmark_id VARCHAR(100) DEFAULT '' NOT NULL;

-- Add spec-style indexes
CREATE INDEX IF NOT EXISTS idx_listings_category_price ON public.products(category_id, price);
CREATE INDEX IF NOT EXISTS idx_listings_landmark ON public.products(landmark_id);
CREATE INDEX IF NOT EXISTS idx_listings_moderation ON public.products(moderation_status) WHERE moderation_status = 'active';
CREATE INDEX IF NOT EXISTS idx_listings_premium ON public.products(premium_status) WHERE premium_status != 'none';

-- Price positive constraint
DO $$ BEGIN
  ALTER TABLE public.products ADD CONSTRAINT chk_price_positive CHECK (price >= 0);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- ====================================================================================
-- 4. CREATE NEW TABLES (Matching Spec Exactly)
-- ====================================================================================

-- 4.1 Category_Specifications (Dynamic Parameter Metadata Store)
CREATE TABLE IF NOT EXISTS public.category_specifications (
    spec_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    listing_id TEXT NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    attribute_key VARCHAR(50) NOT NULL, -- e.g., 'mileage', 'part_type', 'fuel_type', 'salary_type'
    attribute_value TEXT NOT NULL -- e.g., '85,000 km', 'Engine Block', 'Diesel', 'Commission'
);
CREATE INDEX IF NOT EXISTS idx_specs_listing ON public.category_specifications(listing_id);
CREATE INDEX IF NOT EXISTS idx_specs_key_value ON public.category_specifications(attribute_key, attribute_value);

-- 4.2 Saved_Alerts (The Search Retention Engine)
CREATE TABLE IF NOT EXISTS public.saved_alerts (
    alert_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    search_query VARCHAR(255) NOT NULL, -- System tracks this string token for real-time matches
    category_filter hub_category_enum DEFAULT NULL,
    district_filter VARCHAR(50) DEFAULT NULL,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_alerts_user ON public.saved_alerts(user_id);
CREATE INDEX IF NOT EXISTS idx_alerts_query ON public.saved_alerts(search_query);

-- 4.3 Financial_Ledger (Monetization & VAT Compliance Records) — CRITICAL SPEC TABLE
CREATE TABLE IF NOT EXISTS public.financial_ledger (
    tx_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
    listing_id TEXT REFERENCES public.products(id) ON DELETE SET NULL,
    gross_amount_mwk DECIMAL(15, 2) NOT NULL,
    net_revenue_mwk DECIMAL(15, 2) NOT NULL, -- Total revenue after stripping 17.5% digital service tax
    vat_allocated_mwk DECIMAL(15, 2) NOT NULL, -- Stored 17.5% tax component for MRA reporting
    payment_gateway gateway_enum NOT NULL,
    gateway_reference VARCHAR(100) UNIQUE NOT NULL, -- Mobile Money system tracking transaction reference ID
    transaction_status tx_status_enum DEFAULT 'initiated' NOT NULL,
    allocation purchase_enum NOT NULL,
    processed_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ledger_status ON public.financial_ledger(transaction_status);
CREATE INDEX IF NOT EXISTS idx_ledger_reference ON public.financial_ledger(gateway_reference);
CREATE INDEX IF NOT EXISTS idx_ledger_user ON public.financial_ledger(user_id);
CREATE INDEX IF NOT EXISTS idx_ledger_allocation ON public.financial_ledger(allocation);

-- 4.4 Merchant Subscriptions Tracking Table
CREATE TABLE IF NOT EXISTS public.merchant_subscriptions (
    subscription_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    tier merchant_subscription_tier_enum NOT NULL DEFAULT 'free',
    started_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    auto_renew BOOLEAN DEFAULT FALSE NOT NULL,
    payment_reference VARCHAR(100) UNIQUE DEFAULT NULL, -- Links to financial_ledger
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_merch_sub_user ON public.merchant_subscriptions(user_id);
CREATE INDEX IF NOT EXISTS idx_merch_sub_expires ON public.merchant_subscriptions(expires_at);

-- 4.5 Spam/Velocity Detection Log
CREATE TABLE IF NOT EXISTS public.spam_velocity_log (
    log_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    event_type VARCHAR(50) NOT NULL, -- 'listing_created', 'chat_message_sent'
    event_count INTEGER DEFAULT 1 NOT NULL,
    window_start TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    window_end TIMESTAMP WITH TIME ZONE DEFAULT (CURRENT_TIMESTAMP + INTERVAL '10 minutes') NOT NULL,
    is_restricted BOOLEAN DEFAULT FALSE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_spam_user_window ON public.spam_velocity_log(user_id, window_start);

-- 4.6 Price Deviation Flag Table (Fraud Scrubber)
CREATE TABLE IF NOT EXISTS public.price_deviation_flags (
    flag_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    listing_id TEXT NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    seller_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
    listed_price_mwk DECIMAL(15, 2) NOT NULL,
    market_avg_price_mwk DECIMAL(15, 2) NOT NULL,
    deviation_percent NUMERIC(5, 2) NOT NULL, -- How far below market average
    category_keyword VARCHAR(100) NOT NULL,
    is_resolved BOOLEAN DEFAULT FALSE NOT NULL,
    resolved_by TEXT REFERENCES public.users(id) ON DELETE SET NULL,
    resolved_at TIMESTAMP WITH TIME ZONE DEFAULT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_price_flag_unresolved ON public.price_deviation_flags(is_resolved) WHERE is_resolved = FALSE;

-- ====================================================================================
-- 5. PRICING CONFIGURATION TABLE (Single source of truth for all monetization prices)
-- ====================================================================================
CREATE TABLE IF NOT EXISTS public.pricing_config (
    config_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_key VARCHAR(50) UNIQUE NOT NULL, -- 'spotlight_3day', 'spotlight_7day', 'urgent_7day', 'bump_up_5pack', 'silver_monthly', 'gold_monthly'
    product_name VARCHAR(150) NOT NULL,
    price_mwk DECIMAL(15, 2) NOT NULL,
    duration_days INTEGER NOT NULL,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Seed Spec Pricing
INSERT INTO public.pricing_config (product_key, product_name, price_mwk, duration_days) VALUES
    ('spotlight_3day', 'Spotlight Ad (3-Day Top Feed)', 3500.00, 3),
    ('spotlight_7day', 'Spotlight Ad (7-Day Top Feed)', 6000.00, 7),
    ('urgent_7day', 'High-Visibility Urgent Badge (7-Day)', 1500.00, 7),
    ('bump_up_5pack', 'Automated Bump-Up (5-Day Pack)', 4500.00, 5),
    ('silver_monthly', 'Silver Merchant Suite (Monthly)', 35000.00, 30),
    ('gold_monthly', 'Gold Enterprise Workspace (Monthly)', 75000.00, 30)
ON CONFLICT (product_key) DO NOTHING;

-- ====================================================================================
-- 6. HELPER FUNCTION: Calculate 17.5% MRA VAT Split
--  Formula: VAT = Gross × (1 - 1/1.175)
--           Net = Gross - VAT
-- ====================================================================================
CREATE OR REPLACE FUNCTION public.calculate_vat_split(gross_amount_mwk DECIMAL)
RETURNS TABLE (
    vat_component_mwk DECIMAL(15, 2),
    net_revenue_mwk DECIMAL(15, 2)
) AS $$
BEGIN
    vat_component_mwk := ROUND(gross_amount_mwk * (1.0 - 1.0 / 1.175), 2);
    net_revenue_mwk := ROUND(gross_amount_mwk - vat_component_mwk, 2);
    RETURN NEXT;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- ====================================================================================
-- 7. HELPER FUNCTION: Check Spam Velocity & Auto-Restrict
-- ====================================================================================
CREATE OR REPLACE FUNCTION public.check_spam_velocity(
    p_user_id UUID,
    p_event_type VARCHAR,
    p_max_events INTEGER DEFAULT 5,
    p_window_minutes INTEGER DEFAULT 10
)
RETURNS BOOLEAN AS $$
DECLARE
    v_count INTEGER;
    v_is_restricted BOOLEAN := FALSE;
BEGIN
    -- Count events in current window
    SELECT COUNT(*) INTO v_count
    FROM public.spam_velocity_log
    WHERE user_id = p_user_id
      AND event_type = p_event_type
      AND window_start >= (CURRENT_TIMESTAMP - (p_window_minutes || ' minutes')::INTERVAL);

    -- If exceeds threshold, auto-restrict the user
    IF v_count >= p_max_events THEN
        UPDATE public.users
        SET verification_status = 'banned'
        WHERE id = p_user_id;

        v_is_restricted := TRUE;
    END IF;

    -- Log this event
    INSERT INTO public.spam_velocity_log (user_id, event_type, event_count, is_restricted)
    VALUES (p_user_id, p_event_type, 1, v_is_restricted);

    RETURN v_is_restricted;
END;
$$ LANGUAGE plpgsql;

-- ====================================================================================
-- 8. HELPER FUNCTION: Check Price Deviation (Fraud Scrubber)
-- ====================================================================================
CREATE OR REPLACE FUNCTION public.check_price_deviation(
    p_listing_id UUID,
    p_seller_id UUID,
    p_listed_price DECIMAL,
    p_category_keyword VARCHAR
)
RETURNS BOOLEAN AS $$
DECLARE
    v_avg_price DECIMAL(15, 2);
    v_deviation_percent NUMERIC(5, 2);
    v_is_suspicious BOOLEAN := FALSE;
BEGIN
    -- Calculate average market price for similar items
    SELECT COALESCE(AVG(price), 0) INTO v_avg_price
    FROM public.products
    WHERE name ILIKE '%' || p_category_keyword || '%'
      AND id != p_listing_id
      AND created_at > (CURRENT_TIMESTAMP - INTERVAL '90 days');

    -- If no market data, skip check
    IF v_avg_price = 0 THEN
        RETURN FALSE;
    END IF;

    -- Calculate deviation
    v_deviation_percent := ROUND(((v_avg_price - p_listed_price) / v_avg_price * 100), 2);

    -- Flag if listed price is >60% below market average
    IF p_listed_price < v_avg_price AND v_deviation_percent > 60.0 THEN
        INSERT INTO public.price_deviation_flags (
            listing_id, seller_id, listed_price_mwk, market_avg_price_mwk,
            deviation_percent, category_keyword
        ) VALUES (
            p_listing_id, p_seller_id, p_listed_price, v_avg_price,
            v_deviation_percent, p_category_keyword
        );

        -- Auto-flag the listing for review
        UPDATE public.products
        SET moderation_status = 'flagged_scam'
        WHERE id = p_listing_id;

        v_is_suspicious := TRUE;
    END IF;

    RETURN v_is_suspicious;
END;
$$ LANGUAGE plpgsql;

-- ====================================================================================
-- 9. HELPER FUNCTION: Get VAT Report for MRA Compliance
-- ====================================================================================
CREATE OR REPLACE FUNCTION public.generate_vat_report(
    p_start_date DATE,
    p_end_date DATE
)
RETURNS TABLE (
    period_start DATE,
    period_end DATE,
    total_gross_mwk DECIMAL(15, 2),
    total_vat_collected_mwk DECIMAL(15, 2),
    total_net_revenue_mwk DECIMAL(15, 2),
    transaction_count BIGINT,
    by_gateway JSONB,
    by_allocation JSONB
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        p_start_date AS period_start,
        p_end_date AS period_end,
        COALESCE(SUM(fl.gross_amount_mwk), 0) AS total_gross_mwk,
        COALESCE(SUM(fl.vat_allocated_mwk), 0) AS total_vat_collected_mwk,
        COALESCE(SUM(fl.net_revenue_mwk), 0) AS total_net_revenue_mwk,
        COUNT(*) AS transaction_count,
        -- Breakdown by payment gateway
        COALESCE(
            jsonb_object_agg(
                fl.payment_gateway::TEXT,
                jsonb_build_object(
                    'gross', SUM(fl.gross_amount_mwk),
                    'vat', SUM(fl.vat_allocated_mwk),
                    'net', SUM(fl.net_revenue_mwk),
                    'count', COUNT(*)
                )
            ) FILTER (WHERE fl.payment_gateway IS NOT NULL),
            '{}'::JSONB
        ) AS by_gateway,
        -- Breakdown by purchase type
        COALESCE(
            jsonb_object_agg(
                fl.allocation::TEXT,
                jsonb_build_object(
                    'gross', SUM(fl.gross_amount_mwk),
                    'vat', SUM(fl.vat_allocated_mwk),
                    'net', SUM(fl.net_revenue_mwk),
                    'count', COUNT(*)
                )
            ) FILTER (WHERE fl.allocation IS NOT NULL),
            '{}'::JSONB
        ) AS by_allocation
    FROM public.financial_ledger fl
    WHERE fl.transaction_status = 'completed'
      AND fl.processed_at::DATE BETWEEN p_start_date AND p_end_date;
END;
$$ LANGUAGE plpgsql;

-- ====================================================================================
-- 10. HELPER FUNCTION: Process Purchase (VAT-Aware Transaction)
-- ====================================================================================
CREATE OR REPLACE FUNCTION public.process_purchase_with_vat(
    p_user_id TEXT,
    p_gross_amount DECIMAL,
    p_gateway gateway_enum,
    p_gateway_ref VARCHAR,
    p_allocation purchase_enum,
    p_listing_id TEXT DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
    v_tx_id UUID;
    v_vat_split RECORD;
BEGIN
    -- Calculate VAT split
    SELECT * INTO v_vat_split FROM public.calculate_vat_split(p_gross_amount);

    -- Insert into financial ledger
    INSERT INTO public.financial_ledger (
        user_id, listing_id, gross_amount_mwk, net_revenue_mwk,
        vat_allocated_mwk, payment_gateway, gateway_reference,
        transaction_status, allocation
    ) VALUES (
        p_user_id, p_listing_id, p_gross_amount, v_vat_split.net_revenue_mwk,
        v_vat_split.vat_component_mwk, p_gateway, p_gateway_ref,
        'completed', p_allocation
    )
    RETURNING tx_id INTO v_tx_id;

    -- Update product premium status based on allocation
    IF p_listing_id IS NOT NULL AND p_allocation IN ('spotlight_ad', 'urgent_tag', 'bump_up_pack') THEN
        CASE p_allocation
            WHEN 'spotlight_ad' THEN
                UPDATE public.products
                SET premium_status = 'spotlight',
                    premium_expires_at = CURRENT_TIMESTAMP + INTERVAL '7 days',
                    vat_collected_mwk = v_vat_split.vat_component_mwk
                WHERE id = p_listing_id::TEXT;
            WHEN 'urgent_tag' THEN
                UPDATE public.products
                SET premium_status = 'urgent',
                    premium_expires_at = CURRENT_TIMESTAMP + INTERVAL '7 days',
                    vat_collected_mwk = v_vat_split.vat_component_mwk
                WHERE id = p_listing_id::TEXT;
            WHEN 'bump_up_pack' THEN
                UPDATE public.products
                SET premium_status = 'bump_up',
                    premium_expires_at = CURRENT_TIMESTAMP + INTERVAL '5 days',
                    updated_at = CURRENT_TIMESTAMP,
                    vat_collected_mwk = v_vat_split.vat_component_mwk
                WHERE id = p_listing_id::TEXT;
            ELSE
                NULL;
        END CASE;
    END IF;

    -- Handle merchant subscriptions
    IF p_allocation IN ('silver_sub', 'gold_sub') THEN
        DECLARE
            v_tier merchant_subscription_tier_enum;
            v_max_ads INTEGER;
        BEGIN
            v_tier := CASE p_allocation
                WHEN 'silver_sub' THEN 'silver'::merchant_subscription_tier_enum
                WHEN 'gold_sub' THEN 'gold'::merchant_subscription_tier_enum
                ELSE 'free'::merchant_subscription_tier_enum
            END;

            v_max_ads := CASE p_allocation
                WHEN 'silver_sub' THEN 100
                WHEN 'gold_sub' THEN 999999  -- effectively unlimited
                ELSE 15
            END;

            -- Create subscription record
            INSERT INTO public.merchant_subscriptions (
                user_id, tier, expires_at, auto_renew, payment_reference
            ) VALUES (
                p_user_id, v_tier,
                CURRENT_TIMESTAMP + INTERVAL '30 days',
                TRUE, p_gateway_ref
            );

            -- Update user tier
            UPDATE public.users
            SET merchant_subscription_tier = v_tier,
                merchant_subscription_expires_at = CURRENT_TIMESTAMP + INTERVAL '30 days',
                max_active_listings = v_max_ads
            WHERE id = p_user_id;
        END;
    END IF;

    RETURN v_tx_id;
END;
$$ LANGUAGE plpgsql;

-- ====================================================================================
-- 11. RLS Policies for New Tables
-- ====================================================================================
ALTER TABLE public.category_specifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.merchant_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.spam_velocity_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.price_deviation_flags ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pricing_config ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read" ON public.category_specifications FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.saved_alerts FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.financial_ledger FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.merchant_subscriptions FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.spam_velocity_log FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.price_deviation_flags FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.pricing_config FOR SELECT USING (true);

CREATE POLICY "Allow insert" ON public.category_specifications FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.saved_alerts FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.saved_alerts FOR UPDATE USING (true);
CREATE POLICY "Allow delete" ON public.saved_alerts FOR DELETE USING (true);
CREATE POLICY "Allow insert" ON public.financial_ledger FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.financial_ledger FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.merchant_subscriptions FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.merchant_subscriptions FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.spam_velocity_log FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.price_deviation_flags FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.price_deviation_flags FOR UPDATE USING (true);

-- ====================================================================================
-- 12. Daily Bump-Up Cron Function (called by pg_cron or edge function)
-- ====================================================================================
CREATE OR REPLACE FUNCTION public.process_daily_bump_ups()
RETURNS INTEGER AS $$
DECLARE
    v_count INTEGER := 0;
BEGIN
    -- Update created_at / updated_at for active bump_up listings that haven't expired
    UPDATE public.products
    SET updated_at = CURRENT_TIMESTAMP
    WHERE premium_status = 'bump_up'
      AND premium_expires_at > CURRENT_TIMESTAMP
      AND moderation_status = 'active';

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$$ LANGUAGE plpgsql;

-- ====================================================================================
-- 13. Function: Expire Premium Listings
-- ====================================================================================
CREATE OR REPLACE FUNCTION public.expire_premium_listings()
RETURNS INTEGER AS $$
DECLARE
    v_count INTEGER := 0;
BEGIN
    UPDATE public.products
    SET premium_status = 'none',
        premium_expires_at = NULL
    WHERE premium_expires_at < CURRENT_TIMESTAMP
      AND premium_status != 'none';

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$$ LANGUAGE plpgsql;