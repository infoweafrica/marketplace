-- ============================================================
-- WeAfrica Marketplace — Jobs Ecosystem v2
-- CVs, saved jobs, interviews, applicant tracking, employer profiles
-- ============================================================

-- ─── Job Seeker Profiles ──────────────────────────────────
CREATE TABLE IF NOT EXISTS public.job_seeker_profiles (
  id                  TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id             TEXT REFERENCES public.users(id) UNIQUE,
  display_name        TEXT DEFAULT '',
  headline            TEXT DEFAULT '',
  summary             TEXT DEFAULT '',
  photo_url           TEXT,
  cv_url              TEXT,
  cv_filename         TEXT,
  cv_uploaded_at      TIMESTAMPTZ,
  location            TEXT DEFAULT '',
  country_code        TEXT DEFAULT 'KE',
  phone_number        TEXT DEFAULT '',
  email               TEXT DEFAULT '',
  skills              JSONB DEFAULT '[]'::JSONB,
  years_experience    INTEGER DEFAULT 0,
  education_level     TEXT DEFAULT '',
  languages           JSONB DEFAULT '[]'::JSONB,
  desired_salary_min  NUMERIC(12,2),
  desired_salary_max  NUMERIC(12,2),
  currency            TEXT DEFAULT 'KES',
  job_type_preference TEXT DEFAULT 'full-time',
  is_available        BOOLEAN DEFAULT TRUE,
  is_verified         BOOLEAN DEFAULT FALSE,
  verification_level  TEXT DEFAULT 'none',
  profile_completeness INTEGER DEFAULT 0,
  view_count          INTEGER DEFAULT 0,
  is_featured         BOOLEAN DEFAULT FALSE,
  created_at          TIMESTAMPTZ DEFAULT NOW(),
  updated_at          TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Work Experience ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.work_experiences (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seeker_id       TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  company_name    TEXT NOT NULL,
  job_title       TEXT NOT NULL,
  start_date      DATE NOT NULL,
  end_date        DATE,
  is_current      BOOLEAN DEFAULT FALSE,
  description     TEXT DEFAULT '',
  location        TEXT DEFAULT '',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Education ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.education (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seeker_id       TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  institution     TEXT NOT NULL,
  degree          TEXT NOT NULL,
  field_of_study  TEXT DEFAULT '',
  start_date      DATE NOT NULL,
  end_date        DATE,
  is_current      BOOLEAN DEFAULT FALSE,
  grade           TEXT DEFAULT '',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Professional References ──────────────────────────────
CREATE TABLE IF NOT EXISTS public.professional_references (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seeker_id       TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  reference_name  TEXT NOT NULL,
  reference_title TEXT DEFAULT '',
  reference_company TEXT DEFAULT '',
  reference_phone TEXT DEFAULT '',
  reference_email TEXT DEFAULT '',
  relationship    TEXT DEFAULT '',
  is_verified     BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Saved / Bookmarked Jobs ──────────────────────────────
CREATE TABLE IF NOT EXISTS public.saved_jobs (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  job_id          TEXT REFERENCES public.job_posts(id) ON DELETE CASCADE,
  saved_at        TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, job_id)
);

-- ─── Interview Scheduling ─────────────────────────────────
CREATE TABLE IF NOT EXISTS public.interviews (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  application_id  TEXT REFERENCES public.job_applications(id) ON DELETE CASCADE,
  job_id          TEXT REFERENCES public.job_posts(id),
  employer_id     TEXT REFERENCES public.users(id),
  applicant_id    TEXT REFERENCES public.users(id),
  scheduled_at    TIMESTAMPTZ,
  duration_minutes INTEGER DEFAULT 30,
  interview_type  TEXT DEFAULT 'in_person', -- in_person, phone, video, chat
  location        TEXT DEFAULT '',
  meeting_link    TEXT,
  status          TEXT DEFAULT 'scheduled', -- scheduled, confirmed, completed, cancelled, rescheduled
  employer_notes  TEXT DEFAULT '',
  applicant_notes TEXT DEFAULT '',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Applicant Tracking Pipeline ──────────────────────────
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS pipeline_status TEXT DEFAULT 'pending';
-- Pipeline statuses: pending, viewed, shortlisted, interviewing, offer_sent, hired, rejected, withdrawn

CREATE TABLE IF NOT EXISTS public.application_status_log (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  application_id  TEXT REFERENCES public.job_applications(id) ON DELETE CASCADE,
  old_status      TEXT,
  new_status      TEXT NOT NULL,
  changed_by      TEXT REFERENCES public.users(id),
  notes           TEXT DEFAULT '',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Employer Company Profiles ────────────────────────────
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS company_description TEXT DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS company_website TEXT DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS company_size TEXT DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS company_industry TEXT DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS company_logo_url TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS employer_verified BOOLEAN DEFAULT FALSE;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS active_jobs_count INTEGER DEFAULT 0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS total_hires INTEGER DEFAULT 0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS employer_rating NUMERIC(3,2) DEFAULT 0;

-- ─── Job Analytics ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.job_analytics (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  job_id          TEXT REFERENCES public.job_posts(id) ON DELETE CASCADE,
  view_count      INTEGER DEFAULT 0,
  click_count     INTEGER DEFAULT 0,
  application_count INTEGER DEFAULT 0,
  shortlisted_count INTEGER DEFAULT 0,
  hired_count     INTEGER DEFAULT 0,
  conversion_rate  NUMERIC(5,2) DEFAULT 0,
  avg_response_time_hours NUMERIC(8,2) DEFAULT 0,
  recorded_at     TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Indexes ─────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_saved_jobs_user ON public.saved_jobs(user_id);
CREATE INDEX IF NOT EXISTS idx_interviews_app ON public.interviews(application_id);
CREATE INDEX IF NOT EXISTS idx_interviews_status ON public.interviews(status);
CREATE INDEX IF NOT EXISTS idx_app_status_log ON public.application_status_log(application_id);
CREATE INDEX IF NOT EXISTS idx_work_experiences ON public.work_experiences(seeker_id);
CREATE INDEX IF NOT EXISTS idx_education ON public.education(seeker_id);
CREATE INDEX IF NOT EXISTS idx_refs ON public.professional_references(seeker_id);