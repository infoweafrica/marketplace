-- ============================================================
-- WeAfrica Marketplace — Payment Security & Audit Schema
-- Run in Supabase SQL Editor AFTER supabase_schema_admin.sql
-- ============================================================

-- ─── Payment Security ────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.payment_security (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  payment_id      TEXT REFERENCES public.payments(id),
  transaction_id  TEXT,
  alert_type      TEXT NOT NULL,  -- suspicious_transaction, duplicate_payment, failed_attempt, refund_abuse, chargeback_alert, high_value, unusual_location, velocity_check
  severity        TEXT DEFAULT 'medium',  -- low, medium, high, critical
  description     TEXT DEFAULT '',
  amount          NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  buyer_id        TEXT,
  seller_id       TEXT,
  ip_address      TEXT,
  user_agent      TEXT,
  metadata        JSONB DEFAULT '{}'::JSONB,
  status          TEXT DEFAULT 'open',  -- open, investigating, resolved, dismissed
  resolved_by     TEXT,
  resolved_at     TIMESTAMPTZ,
  notes           TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Payment Audit Log ───────────────────────────────────
CREATE TABLE IF NOT EXISTS public.payment_audit_log (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  admin_id        TEXT,
  admin_email     TEXT DEFAULT '',
  action          TEXT NOT NULL,  -- approve_payout, reject_payout, process_withdrawal, reject_withdrawal, change_commission, refund_payment, mark_failed, verify_payment, export_report
  entity_type     TEXT,  -- payment, payout, withdrawal, commission, subscription
  entity_id       TEXT,
  amount          NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  reason          TEXT,
  previous_value  JSONB DEFAULT '{}'::JSONB,
  new_value       JSONB DEFAULT '{}'::JSONB,
  ip_address      TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Payment Reports ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.payment_reports (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  report_type     TEXT NOT NULL,  -- daily_revenue, monthly_revenue, seller_payout, tax_report, commission_report, failed_payment
  period_start    DATE NOT NULL,
  period_end      DATE NOT NULL,
  country_code    TEXT DEFAULT 'KE',
  total_revenue   NUMERIC(12,2) DEFAULT 0,
  total_commission NUMERIC(12,2) DEFAULT 0,
  total_payouts   NUMERIC(12,2) DEFAULT 0,
  total_failed    NUMERIC(12,2) DEFAULT 0,
  transaction_count INTEGER DEFAULT 0,
  report_data     JSONB DEFAULT '{}'::JSONB,
  generated_by    TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Seed Payment Security alerts ────────────────────────
INSERT INTO public.payment_security (id, transaction_id, alert_type, severity, description, amount, currency, buyer_id, status) VALUES
('sec-01', 'TXN-2026-001', 'high_value', 'medium', 'Transaction above KES 50,000 threshold', 85000, 'MWK', 'seller-mw-01', 'open'),
('sec-02', 'TXN-2026-002', 'duplicate_payment', 'high', 'Same amount charged twice within 2 minutes', 4500, 'MWK', 'seller-mw-02', 'investigating'),
('sec-03', 'TXN-2026-003', 'failed_attempt', 'low', '3 failed payment attempts from same IP', 0, 'MWK', NULL, 'open'),
('sec-04', 'TXN-2026-004', 'suspicious_transaction', 'critical', 'Unusual large payment from new buyer account', 125000, 'MWK', 'seller-mw-03', 'open'),
('sec-05', 'TXN-2026-005', 'chargeback_alert', 'high', 'Chargeback received from bank for completed order', 32000, 'KES', 'seller-mw-01', 'open')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Payment Audit entries ──────────────────────────
INSERT INTO public.payment_audit_log (id, admin_id, admin_email, action, entity_type, entity_id, amount, currency, reason) VALUES
('audit-01', 'admin-01', 'wawabtz@gmail.com', 'approve_payout', 'payout', 'payout-01', 45000, 'MWK', 'Monthly seller payout approved'),
('audit-02', 'admin-01', 'wawabtz@gmail.com', 'verify_payment', 'payment', 'TXN-2026-001', 8500, 'MWK', 'Payment verified successfully'),
('audit-03', 'admin-01', 'wawabtz@gmail.com', 'change_commission', 'commission', NULL, 0, 'KES', 'Updated Kenya seller fee from 5% to 4.5%'),
('audit-04', 'admin-03', 'accounts@weafrica.app', 'process_withdrawal', 'withdrawal', NULL, 15000, 'MWK', 'Withdrawal processed to mobile money'),
('audit-05', 'admin-03', 'accounts@weafrica.app', 'reject_payout', 'payout', 'payout-02', 22000, 'MWK', 'Incomplete bank details')
ON CONFLICT (id) DO NOTHING;

-- ─── Indexes ─────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_paysec_alert_type ON public.payment_security(alert_type);
CREATE INDEX IF NOT EXISTS idx_paysec_severity   ON public.payment_security(severity);
CREATE INDEX IF NOT EXISTS idx_paysec_status     ON public.payment_security(status);
CREATE INDEX IF NOT EXISTS idx_paysec_created    ON public.payment_security(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_payaudit_admin    ON public.payment_audit_log(admin_id);
CREATE INDEX IF NOT EXISTS idx_payaudit_action   ON public.payment_audit_log(action);
CREATE INDEX IF NOT EXISTS idx_payaudit_created  ON public.payment_audit_log(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_payreports_type   ON public.payment_reports(report_type);
CREATE INDEX IF NOT EXISTS idx_payreports_period ON public.payment_reports(period_start, period_end);

-- ─── RLS Policies ───────────────────────────────────────
ALTER TABLE public.payment_security     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_audit_log    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_reports      ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read" ON public.payment_security     FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.payment_audit_log    FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.payment_reports      FOR SELECT USING (true);

CREATE POLICY "Allow insert" ON public.payment_security     FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.payment_security     FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.payment_audit_log    FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.payment_reports      FOR INSERT WITH CHECK (true);

-- ─── Function: Get payment overview stats ─────────────────
CREATE OR REPLACE FUNCTION public.get_payment_overview(p_country_code TEXT DEFAULT NULL)
RETURNS JSONB AS $$
DECLARE
  result JSONB;
  v_total_revenue NUMERIC := 0;
  v_pending_payments NUMERIC := 0;
  v_failed_payments NUMERIC := 0;
  v_today_sales NUMERIC := 0;
  v_commission_earned NUMERIC := 0;
  v_payouts_pending NUMERIC := 0;
BEGIN
  SELECT COALESCE(SUM(amount), 0) INTO v_total_revenue FROM public.platform_revenue WHERE status = 'settled' AND (p_country_code IS NULL OR country_code = p_country_code);
  SELECT COALESCE(SUM(total_amount), 0) INTO v_pending_payments FROM public.orders WHERE payment_status = 'pending' AND (p_country_code IS NULL OR country_code = 'KE');
  SELECT COALESCE(SUM(total_amount), 0) INTO v_failed_payments FROM public.orders WHERE payment_status = 'failed';
  SELECT COALESCE(SUM(amount), 0) INTO v_today_sales FROM public.platform_revenue WHERE created_at::DATE = CURRENT_DATE AND (p_country_code IS NULL OR country_code = p_country_code);
  SELECT COALESCE(SUM(amount), 0) INTO v_commission_earned FROM public.platform_revenue WHERE revenue_type = 'commission' AND status = 'settled' AND (p_country_code IS NULL OR country_code = p_country_code);
  SELECT COALESCE(SUM(amount), 0) INTO v_payouts_pending FROM public.seller_payouts WHERE status = 'pending';

  result := jsonb_build_object(
    'total_revenue', v_total_revenue,
    'pending_payments', v_pending_payments,
    'failed_payments', v_failed_payments,
    'today_sales', v_today_sales,
    'commission_earned', v_commission_earned,
    'payouts_pending', v_payouts_pending
  );
  RETURN result;
END;
$$ LANGUAGE plpgsql;

-- ─── Function: Log payment audit ─────────────────────────
CREATE OR REPLACE FUNCTION public.log_payment_audit(
  p_admin_id TEXT,
  p_admin_email TEXT,
  p_action TEXT,
  p_entity_type TEXT DEFAULT NULL,
  p_entity_id TEXT DEFAULT NULL,
  p_amount NUMERIC DEFAULT 0,
  p_currency TEXT DEFAULT 'KES',
  p_reason TEXT DEFAULT NULL
)
RETURNS void AS $$
BEGIN
  INSERT INTO public.payment_audit_log (admin_id, admin_email, action, entity_type, entity_id, amount, currency, reason)
  VALUES (p_admin_id, p_admin_email, p_action, p_entity_type, p_entity_id, p_amount, p_currency, p_reason);
END;
$$ LANGUAGE plpgsql;