-- Atomic withdrawal request: checks available balance, deducts it, and
-- records both the withdrawal request and the wallet ledger entry in one
-- transaction, so a request can never deduct the balance without a matching
-- withdrawal row (or vice versa) if something fails partway through.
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
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Withdrawal amount must be greater than zero';
  END IF;

  SELECT id, available_balance, currency INTO v_wallet_id, v_available, v_currency
  FROM public.seller_wallets
  WHERE user_id = p_user_id
  FOR UPDATE;

  IF v_wallet_id IS NULL THEN
    RAISE EXCEPTION 'No wallet found for this user';
  END IF;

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
