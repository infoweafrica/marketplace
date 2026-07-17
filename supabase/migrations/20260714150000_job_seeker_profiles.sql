-- job_seeker_profiles was only ever defined in the loose root-level
-- supabase_schema_jobs_v2.sql file, which was never actually applied to the
-- live database — the app's Job Seeker Profile screen has been failing to
-- save with "Could not find the 'display_name' column ... in the schema
-- cache" as a result. CREATE TABLE IF NOT EXISTS + ADD COLUMN IF NOT EXISTS
-- on every column makes this safe to run whether the table is fully
-- missing or only partially created.
CREATE TABLE IF NOT EXISTS public.job_seeker_profiles (
  id                  TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id             TEXT REFERENCES public.users(id) UNIQUE,
  created_at          TIMESTAMPTZ DEFAULT NOW(),
  updated_at          TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS display_name TEXT DEFAULT '';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS headline TEXT DEFAULT '';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS summary TEXT DEFAULT '';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS photo_url TEXT;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS cv_url TEXT;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS cv_filename TEXT;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS cv_uploaded_at TIMESTAMPTZ;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS location TEXT DEFAULT '';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS country_code TEXT DEFAULT 'MW';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS phone_number TEXT DEFAULT '';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS email TEXT DEFAULT '';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS skills JSONB DEFAULT '[]'::JSONB;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS years_experience INTEGER DEFAULT 0;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS education_level TEXT DEFAULT '';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS languages JSONB DEFAULT '[]'::JSONB;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS desired_salary_min NUMERIC(12,2);
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS desired_salary_max NUMERIC(12,2);
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS currency TEXT DEFAULT 'MWK';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS job_type_preference TEXT DEFAULT 'full-time';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS is_available BOOLEAN DEFAULT TRUE;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS is_verified BOOLEAN DEFAULT FALSE;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS verification_level TEXT DEFAULT 'none';
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS profile_completeness INTEGER DEFAULT 0;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS view_count INTEGER DEFAULT 0;
ALTER TABLE public.job_seeker_profiles ADD COLUMN IF NOT EXISTS is_featured BOOLEAN DEFAULT FALSE;

CREATE INDEX IF NOT EXISTS idx_job_seeker_profiles_user ON public.job_seeker_profiles(user_id);

ALTER TABLE public.job_seeker_profiles ENABLE ROW LEVEL SECURITY;

-- Uses public.current_uid() (JWT 'sub' claim as text) rather than
-- auth.uid()::text — auth.uid() casts sub to ::uuid internally and errors on
-- Firebase's non-UUID user ids, so it fails at the moment a real request
-- tries to evaluate it, not just at policy-creation time.
CREATE OR REPLACE FUNCTION public.current_uid() RETURNS TEXT
LANGUAGE sql STABLE
AS $sql$
  SELECT NULLIF(auth.jwt()->>'sub', '');
$sql$;

DO $$ BEGIN
  CREATE POLICY "Users manage their own job seeker profile"
    ON public.job_seeker_profiles
    FOR ALL
    USING (public.current_uid() = user_id)
    WITH CHECK (public.current_uid() = user_id);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE POLICY "Job seeker profiles are publicly readable"
    ON public.job_seeker_profiles
    FOR SELECT
    USING (true);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
