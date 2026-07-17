-- ============================================================
-- WeAfrica Marketplace — Escrow & Escrow System
-- 3-Step Secure Payment Flow
-- ============================================================

-- Escrow Transactions table
CREATE TABLE IF NOT EXISTS public.escrow_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    listing_id TEXT NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
    listing_title VARCHAR(255) NOT NULL DEFAULT '',
    buyer_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
    seller_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
    amount DECIMAL(15, 2) NOT NULL,
    currency VARCHAR(10) DEFAULT 'MWK' NOT NULL,
    status VARCHAR(50) DEFAULT 'pendingBuyerPayment' NOT NULL,
    -- Escrow states: pendingBuyerPayment, fundsHeld, awaitingConfirmation, completed, disputed, resolvedBuyer, resolvedSeller, cancelled, expired
    payment_provider VARCHAR(50), -- flutterwave, paychangu, airtel_money, tnm_mpamba
    payment_reference VARCHAR(100),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    funds_held_at TIMESTAMP WITH TIME ZONE,
    delivered_at TIMESTAMP WITH TIME ZONE,
    confirmed_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,
    expires_at TIMESTAMP WITH TIME ZONE DEFAULT (CURRENT_TIMESTAMP + INTERVAL '72 hours'),
    dispute_reason TEXT,
    dispute_raised_by TEXT REFERENCES public.users(id),
    dispute_raised_at TIMESTAMP WITH TIME ZONE,
    resolution VARCHAR(50),
    resolution_notes TEXT
);

CREATE INDEX IF NOT EXISTS idx_escrow_buyer ON public.escrow_transactions(buyer_id);
CREATE INDEX IF NOT EXISTS idx_escrow_seller ON public.escrow_transactions(seller_id);
CREATE INDEX IF NOT EXISTS idx_escrow_status ON public.escrow_transactions(status);
CREATE INDEX IF NOT EXISTS idx_escrow_listing ON public.escrow_transactions(listing_id);

-- Device fingerprints table (anti-fraud)
CREATE TABLE IF NOT EXISTS public.device_fingerprints (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    fingerprint_hash VARCHAR(128) NOT NULL,
    platform VARCHAR(20), -- android, ios, web
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_seen_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_device_user ON public.device_fingerprints(user_id);
CREATE INDEX IF NOT EXISTS idx_device_hash ON public.device_fingerprints(fingerprint_hash);
CREATE UNIQUE INDEX IF NOT EXISTS idx_device_user_fingerprint ON public.device_fingerprints(user_id, fingerprint_hash);

-- Function: Check if fingerprint is associated with a banned user
CREATE OR REPLACE FUNCTION public.check_device_ban(
    p_fingerprint_hash VARCHAR
) RETURNS BOOLEAN AS $$
DECLARE
    v_banned_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_banned_count
    FROM public.device_fingerprints df
    JOIN public.users u ON df.user_id = u.id
    WHERE df.fingerprint_hash = p_fingerprint_hash
      AND u.verification_status = 'banned';

    RETURN v_banned_count > 0;
END;
$$ LANGUAGE plpgsql;

-- Function: Auto-expire escrow transactions past 72 hours
CREATE OR REPLACE FUNCTION public.expire_escrow_transactions()
RETURNS INTEGER AS $$
DECLARE
    v_count INTEGER := 0;
BEGIN
    UPDATE public.escrow_transactions
    SET status = 'expired'
    WHERE expires_at < CURRENT_TIMESTAMP
      AND status IN ('pendingBuyerPayment', 'fundsHeld', 'awaitingConfirmation');

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$$ LANGUAGE plpgsql;

-- RLS Policies
ALTER TABLE public.escrow_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.device_fingerprints ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read" ON public.escrow_transactions FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.device_fingerprints FOR SELECT USING (true);
CREATE POLICY "Allow insert" ON public.escrow_transactions FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.escrow_transactions FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.device_fingerprints FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.device_fingerprints FOR UPDATE USING (true);