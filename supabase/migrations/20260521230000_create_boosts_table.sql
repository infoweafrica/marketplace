-- Boost / Promotion system for WeAfrica Marketplace
-- Supports: products, jobs, services, vehicles, events, and more

CREATE TABLE IF NOT EXISTS public.boosts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    user_id TEXT NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,

    -- What is being boosted
    target_type TEXT NOT NULL CHECK (target_type IN (
        'product', 'job', 'service', 'vehicle', 'event', 'post', 'music'
    )),
    target_id TEXT NOT NULL,

    -- Package
    package_type TEXT NOT NULL CHECK (package_type IN (
        'basic', 'popular', 'premium', 'mega'
    )),

    -- Payment
    amount NUMERIC NOT NULL CHECK (amount > 0),
    currency TEXT NOT NULL DEFAULT 'MWK',
    transaction_id TEXT,
    payment_status TEXT NOT NULL DEFAULT 'pending' CHECK (payment_status IN (
        'pending', 'paid', 'failed', 'refunded'
    )),

    -- Timing
    start_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    end_at TIMESTAMPTZ NOT NULL,

    -- State
    is_active BOOLEAN NOT NULL DEFAULT false,

    -- Analytics
    impressions INTEGER NOT NULL DEFAULT 0,
    clicks INTEGER NOT NULL DEFAULT 0,
    contacts INTEGER NOT NULL DEFAULT 0,
    conversions INTEGER NOT NULL DEFAULT 0,

    -- Metadata
    location_target TEXT, -- e.g., 'MW', 'Lilongwe'
    audience_target JSONB, -- for future audience targeting
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_boosts_user_id ON public.boosts(user_id);
CREATE INDEX IF NOT EXISTS idx_boosts_target ON public.boosts(target_type, target_id);
CREATE INDEX IF NOT EXISTS idx_boosts_active ON public.boosts(is_active) WHERE is_active = true;
CREATE INDEX IF NOT EXISTS idx_boosts_end_at ON public.boosts(end_at) WHERE is_active = true;

-- Function: Auto-expire boosts
CREATE OR REPLACE FUNCTION public.expire_boosts()
RETURNS void AS $$
BEGIN
    UPDATE public.boosts
    SET is_active = false, updated_at = now()
    WHERE is_active = true AND end_at < now();
END;
$$ LANGUAGE plpgsql;

-- Package pricing (stored as function for easy updates)
CREATE OR REPLACE FUNCTION public.boost_pricing(package_type TEXT)
RETURNS TABLE (amount NUMERIC, currency TEXT, duration_hours INT) AS $$
BEGIN
    CASE package_type
        WHEN 'basic' THEN
            RETURN QUERY SELECT 500::NUMERIC, 'MWK'::TEXT, 24::INT;
        WHEN 'popular' THEN
            RETURN QUERY SELECT 1500::NUMERIC, 'MWK'::TEXT, 72::INT;
        WHEN 'premium' THEN
            RETURN QUERY SELECT 3500::NUMERIC, 'MWK'::TEXT, 168::INT;
        WHEN 'mega' THEN
            RETURN QUERY SELECT 7000::NUMERIC, 'MWK'::TEXT, 336::INT;
        ELSE
            RETURN QUERY SELECT 0::NUMERIC, 'MWK'::TEXT, 0::INT;
    END CASE;
END;
$$ LANGUAGE plpgsql;

-- RLS policies
ALTER TABLE public.boosts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own boosts"
ON public.boosts FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Anyone can view active boosts"
ON public.boosts FOR SELECT
USING (is_active = true);

CREATE POLICY "Users can insert their own boosts"
ON public.boosts FOR INSERT
WITH CHECK (auth.uid() = user_id);

