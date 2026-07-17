-- seller_wallets/wallet_transactions were designed against
-- supabase_schema_trust.sql (never applied), and 20260714130000_wallet_
-- withdrawal_rpc.sql's request_withdrawal() references public.seller_wallets
-- directly — meaning that RPC has never actually worked; the table it reads
-- and writes doesn't exist. The withdrawal feature built earlier this
-- session was never actually functional in production.
--
-- withdrawals is a THIRD table request_withdrawal() and admin_repository_
-- impl.dart both depend on (getWithdrawals/approveWithdrawal/
-- rejectWithdrawal) that isn't in supabase_schema_trust.sql at all — defined
-- here directly from those two call sites' actual column usage (user_id,
-- amount, currency, net_amount, method, recipient_phone, status, notes).
CREATE TABLE IF NOT EXISTS public.seller_wallets (
  id                TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id           TEXT REFERENCES public.users(id) UNIQUE,
  currency          TEXT DEFAULT 'MWK',
  available_balance NUMERIC(12,2) DEFAULT 0,
  pending_balance   NUMERIC(12,2) DEFAULT 0,
  withdrawn_balance NUMERIC(12,2) DEFAULT 0,
  total_earned      NUMERIC(12,2) DEFAULT 0,
  last_payout_at    TIMESTAMPTZ,
  created_at        TIMESTAMPTZ DEFAULT NOW(),
  updated_at        TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.wallet_transactions (
  id               TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  wallet_id        TEXT REFERENCES public.seller_wallets(id),
  user_id          TEXT REFERENCES public.users(id),
  transaction_type TEXT NOT NULL,
  amount           NUMERIC(12,2) DEFAULT 0,
  currency         TEXT DEFAULT 'MWK',
  reference_id     TEXT,
  reference_type   TEXT,
  status           TEXT DEFAULT 'completed',
  description      TEXT DEFAULT '',
  created_at       TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.withdrawals (
  id               TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id          TEXT REFERENCES public.users(id),
  amount           NUMERIC(12,2) NOT NULL,
  currency         TEXT DEFAULT 'MWK',
  net_amount       NUMERIC(12,2),
  method           TEXT NOT NULL,
  recipient_phone  TEXT,
  status           TEXT DEFAULT 'pending',
  notes            TEXT,
  created_at       TIMESTAMPTZ DEFAULT NOW(),
  updated_at       TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_wallet_user ON public.seller_wallets(user_id);
CREATE INDEX IF NOT EXISTS idx_wtx_wallet ON public.wallet_transactions(wallet_id);
CREATE INDEX IF NOT EXISTS idx_wtx_user ON public.wallet_transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_withdrawals_user ON public.withdrawals(user_id);
CREATE INDEX IF NOT EXISTS idx_withdrawals_status ON public.withdrawals(status);

-- Seed a wallet row for every existing seller so fetchWallet() doesn't
-- return null indefinitely for accounts that predate this table.
INSERT INTO public.seller_wallets (user_id, currency)
SELECT id, COALESCE(currency_code, 'MWK') FROM public.users WHERE role = 'seller'
ON CONFLICT (user_id) DO NOTHING;

ALTER TABLE public.seller_wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wallet_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.withdrawals ENABLE ROW LEVEL SECURITY;

-- All real writes to these three tables go through request_withdrawal()
-- (SECURITY DEFINER, runs as table owner, bypasses RLS) or the admin panel
-- (is_admin()) — no client-side code ever inserts/updates these directly,
-- so client access is read-only-on-your-own-row.
DROP POLICY IF EXISTS "seller_wallets_owner_read" ON public.seller_wallets;
CREATE POLICY "seller_wallets_owner_read" ON public.seller_wallets FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
DROP POLICY IF EXISTS "seller_wallets_admin_write" ON public.seller_wallets;
CREATE POLICY "seller_wallets_admin_write" ON public.seller_wallets FOR UPDATE TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "wallet_transactions_owner_read" ON public.wallet_transactions;
CREATE POLICY "wallet_transactions_owner_read" ON public.wallet_transactions FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
DROP POLICY IF EXISTS "wallet_transactions_admin_insert" ON public.wallet_transactions;
CREATE POLICY "wallet_transactions_admin_insert" ON public.wallet_transactions FOR INSERT TO authenticated
  WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "withdrawals_owner_read" ON public.withdrawals;
CREATE POLICY "withdrawals_owner_read" ON public.withdrawals FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
DROP POLICY IF EXISTS "withdrawals_admin_update" ON public.withdrawals;
CREATE POLICY "withdrawals_admin_update" ON public.withdrawals FOR UPDATE TO authenticated
  USING (public.is_admin());

-- request_withdrawal() previously raised "No wallet found for this user" for
-- any seller who signed up after the one-time seed above (or before this
-- migration existed at all) — self-heal by creating the wallet row on first
-- withdrawal attempt instead of requiring a separate provisioning step.
--
-- SECURITY DEFINER runs as the table owner, bypassing RLS entirely — which
-- means p_user_id being merely "a text parameter the client sends" is not
-- safe by itself. Without the ownership check below, any authenticated
-- caller could pass a *different* seller's user_id and this function would
-- happily deduct from and withdraw that seller's wallet, since RLS (which
-- would normally block cross-user writes) never runs here. Any SECURITY
-- DEFINER function that takes a user-id-shaped parameter needs this same
-- explicit check — the elevated privileges are the whole reason RLS can't
-- catch a mismatch for it.
CREATE OR REPLACE FUNCTION public.request_withdrawal(
  p_user_id TEXT,
  p_amount NUMERIC,
  p_method TEXT,
  p_recipient_phone TEXT
) RETURNS TEXT AS $$
DECLARE
  v_wallet_id TEXT;
  v_available NUMERIC;
  v_currency TEXT;
  v_withdrawal_id TEXT;
BEGIN
  IF p_user_id <> public.current_uid() AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Not authorized to withdraw from this wallet';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Withdrawal amount must be greater than zero';
  END IF;

  INSERT INTO public.seller_wallets (user_id, currency)
  VALUES (p_user_id, 'MWK')
  ON CONFLICT (user_id) DO NOTHING;

  SELECT id, available_balance, currency INTO v_wallet_id, v_available, v_currency
  FROM public.seller_wallets
  WHERE user_id = p_user_id
  FOR UPDATE;

  IF p_amount > v_available THEN
    RAISE EXCEPTION 'Withdrawal amount exceeds available balance';
  END IF;

  UPDATE public.seller_wallets
  SET available_balance = available_balance - p_amount,
      updated_at = NOW()
  WHERE id = v_wallet_id;

  INSERT INTO public.withdrawals (user_id, amount, currency, net_amount, method, recipient_phone, status)
  VALUES (p_user_id, p_amount, v_currency, p_amount, p_method, p_recipient_phone, 'pending')
  RETURNING id INTO v_withdrawal_id;

  INSERT INTO public.wallet_transactions (wallet_id, user_id, transaction_type, amount, currency, reference_id, reference_type, status, description)
  VALUES (v_wallet_id, p_user_id, 'withdrawal', -p_amount, v_currency, v_withdrawal_id, 'withdrawal', 'pending', 'Withdrawal request');

  RETURN v_withdrawal_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
