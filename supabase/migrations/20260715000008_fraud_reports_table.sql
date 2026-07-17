-- fraud_reports was designed against supabase_schema_trust.sql (never
-- applied) — admin_repository_impl.dart's getFraudReports/resolveFraudReport
-- (status, resolution, reviewed_at, filtered by status/severity) is the only
-- confirmed caller in lib/; no client-side "report this seller" flow writes
-- to it yet, so this is admin-read/write only for now.
CREATE TABLE IF NOT EXISTS public.fraud_reports (
  id               TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  reported_user_id TEXT REFERENCES public.users(id),
  reported_by      TEXT REFERENCES public.users(id),
  report_type      TEXT DEFAULT 'scam',
  reason           TEXT DEFAULT '',
  description      TEXT DEFAULT '',
  evidence_urls    JSONB DEFAULT '[]'::JSONB,
  severity         TEXT DEFAULT 'medium',
  status           TEXT DEFAULT 'pending',
  reviewed_by      TEXT,
  reviewed_at      TIMESTAMPTZ,
  resolution       TEXT,
  created_at       TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_fraud_reported ON public.fraud_reports(reported_user_id);
CREATE INDEX IF NOT EXISTS idx_fraud_status ON public.fraud_reports(status);
CREATE INDEX IF NOT EXISTS idx_fraud_severity ON public.fraud_reports(severity);

ALTER TABLE public.fraud_reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "fraud_reports_admin_only" ON public.fraud_reports;
CREATE POLICY "fraud_reports_admin_only" ON public.fraud_reports FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());
