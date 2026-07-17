-- ============================================================
-- WeAfrica Marketplace — Jobs & Employment Schema
-- Run in Supabase SQL Editor after the main schema
-- ============================================================

-- ─── Job Posts table ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.job_posts (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  employer_id     TEXT REFERENCES public.users(id),
  company_name    TEXT DEFAULT '',
  title           TEXT NOT NULL,
  description     TEXT DEFAULT '',
  salary          TEXT DEFAULT '',
  salary_min      NUMERIC(12,2) DEFAULT 0,
  salary_max      NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  location        TEXT DEFAULT '',
  job_type        TEXT DEFAULT 'full-time',
  category        TEXT DEFAULT '',
  requirements    TEXT DEFAULT '',
  skills          JSONB DEFAULT '[]'::JSONB,
  contact_email   TEXT,
  contact_phone   TEXT,
  status          TEXT DEFAULT 'pending',
  moderation_status TEXT DEFAULT 'pending',
  rejection_reason TEXT,
  is_featured     BOOLEAN DEFAULT FALSE,
  expires_at      TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '30 days'),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Job Applications table ───────────────────────────────
CREATE TABLE IF NOT EXISTS public.job_applications (
  id            TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  job_id        TEXT REFERENCES public.job_posts(id),
  applicant_id  TEXT REFERENCES public.users(id),
  applicant_name TEXT DEFAULT '',
  email         TEXT DEFAULT '',
  phone_number  TEXT DEFAULT '',
  cv_url        TEXT,
  cover_letter  TEXT DEFAULT '',
  message       TEXT DEFAULT '',
  status        TEXT DEFAULT 'pending',
  employer_notes TEXT,
  reviewed_at   TIMESTAMPTZ,
  applied_at    TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Indexes ──────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_jobs_employer    ON public.job_posts(employer_id);
CREATE INDEX IF NOT EXISTS idx_jobs_status      ON public.job_posts(status);
CREATE INDEX IF NOT EXISTS idx_jobs_type        ON public.job_posts(job_type);
CREATE INDEX IF NOT EXISTS idx_jobs_location    ON public.job_posts(location);
CREATE INDEX IF NOT EXISTS idx_jobs_created     ON public.job_posts(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_jobs_featured    ON public.job_posts(is_featured);

CREATE INDEX IF NOT EXISTS idx_apps_job         ON public.job_applications(job_id);
CREATE INDEX IF NOT EXISTS idx_apps_applicant   ON public.job_applications(applicant_id);
CREATE INDEX IF NOT EXISTS idx_apps_status      ON public.job_applications(status);

-- ─── RLS Policies ────────────────────────────────────────
ALTER TABLE public.job_posts        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_applications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read" ON public.job_posts        FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.job_applications FOR SELECT USING (true);

CREATE POLICY "Allow insert" ON public.job_posts        FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.job_posts        FOR UPDATE USING (true);
CREATE POLICY "Allow delete" ON public.job_posts        FOR DELETE USING (true);

CREATE POLICY "Allow insert" ON public.job_applications FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.job_applications FOR UPDATE USING (true);