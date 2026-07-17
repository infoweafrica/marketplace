-- ============================================================
-- WeAfrica Marketplace — Vehicles, Job Seekers & Employers Schema
-- Run AFTER supabase_schema.sql and supabase_schema_jobs.sql
-- ============================================================

-- ═══════════════════════════════════════════════════════════
-- VERTICAL 1: Vehicles
-- ═══════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.vehicles (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id),
  seller_name     TEXT DEFAULT '',
  seller_phone    TEXT DEFAULT '',
  title           TEXT NOT NULL,
  description     TEXT DEFAULT '',
  make            TEXT NOT NULL,
  model           TEXT NOT NULL,
  year            INTEGER NOT NULL,
  mileage_km      INTEGER DEFAULT 0,
  condition       TEXT DEFAULT 'used',  -- new, used, certified_preowned
  transmission    TEXT DEFAULT 'manual',  -- manual, automatic
  fuel_type       TEXT DEFAULT 'petrol',  -- petrol, diesel, electric, hybrid
  body_type       TEXT DEFAULT '',  -- sedan, suv, truck, van, hatchback, coupe, motorcycle
  color           TEXT DEFAULT '',
  price           NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  is_negotiable   BOOLEAN DEFAULT TRUE,
  has_warranty    BOOLEAN DEFAULT FALSE,
  warranty_details TEXT,
  registration_number TEXT,
  vin_number      TEXT,
  ownership_type  TEXT DEFAULT 'private',  -- private, dealer, bank_repo
  ownership_docs  JSONB DEFAULT '[]'::JSONB,
  image_urls      JSONB DEFAULT '[]'::JSONB,
  video_urls      JSONB DEFAULT '[]'::JSONB,
  vehicle_history TEXT,
  inspection_status TEXT DEFAULT 'none',  -- none, pending, passed, failed
  inspection_date TIMESTAMPTZ,
  inspection_report_url TEXT,
  country_code    TEXT DEFAULT 'KE',
  location        TEXT DEFAULT '',
  area            TEXT DEFAULT '',
  latitude        NUMERIC(10,7),
  longitude       NUMERIC(10,7),
  is_sold         BOOLEAN DEFAULT FALSE,
  sold_at         TIMESTAMPTZ,
  sold_to         TEXT,
  moderation_status TEXT DEFAULT 'pending',
  rejection_reason TEXT,
  view_count      INTEGER DEFAULT 0,
  inquiry_count   INTEGER DEFAULT 0,
  share_count     INTEGER DEFAULT 0,
  is_featured     BOOLEAN DEFAULT FALSE,
  featured_until  TIMESTAMPTZ,
  is_urgent       BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW(),
  expires_at      TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '30 days')
);

-- Vehicle images gallery
CREATE TABLE IF NOT EXISTS public.vehicle_images (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  vehicle_id      TEXT REFERENCES public.vehicles(id) ON DELETE CASCADE,
  url             TEXT NOT NULL,
  caption         TEXT DEFAULT '',
  sort_order      INTEGER DEFAULT 0,
  is_primary      BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Vehicle inspections
CREATE TABLE IF NOT EXISTS public.vehicle_inspections (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  vehicle_id      TEXT REFERENCES public.vehicles(id),
  inspector_id    TEXT REFERENCES public.users(id),
  inspector_name  TEXT DEFAULT '',
  overall_score   NUMERIC(3,1) DEFAULT 0,  -- 0.0 to 10.0
  engine_score    NUMERIC(3,1) DEFAULT 0,
  body_score      NUMERIC(3,1) DEFAULT 0,
  interior_score  NUMERIC(3,1) DEFAULT 0,
  tires_score     NUMERIC(3,1) DEFAULT 0,
  electronics_score NUMERIC(3,1) DEFAULT 0,
  notes           TEXT DEFAULT '',
  photos          JSONB DEFAULT '[]'::JSONB,
  status          TEXT DEFAULT 'pending',  -- pending, passed, failed
  passed_at       TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Vehicle inquiries (buyer → seller)
CREATE TABLE IF NOT EXISTS public.vehicle_inquiries (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  vehicle_id      TEXT REFERENCES public.vehicles(id),
  buyer_id        TEXT REFERENCES public.users(id),
  buyer_name      TEXT DEFAULT '',
  buyer_phone     TEXT DEFAULT '',
  message         TEXT DEFAULT '',
  offer_price     NUMERIC(12,2),
  is_read         BOOLEAN DEFAULT FALSE,
  status          TEXT DEFAULT 'pending',  -- pending, replied, scheduled_viewing, closed
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ═══════════════════════════════════════════════════════════
-- VERTICAL 2: Job Seekers
-- ═══════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.job_seekers (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) UNIQUE,
  display_name    TEXT NOT NULL,
  headline        TEXT DEFAULT '',
  summary         TEXT DEFAULT '',
  phone_number    TEXT DEFAULT '',
  email           TEXT DEFAULT '',
  location        TEXT DEFAULT '',
  country_code    TEXT DEFAULT 'KE',
  profile_photo   TEXT,
  skills          JSONB DEFAULT '[]'::JSONB,
  years_experience NUMERIC(4,1) DEFAULT 0,
  education_level TEXT DEFAULT '',  -- high_school, diploma, bachelors, masters, phd
  education_detail TEXT DEFAULT '',
  certifications  JSONB DEFAULT '[]'::JSONB,
  languages       JSONB DEFAULT '[]'::JSONB,
  availability    TEXT DEFAULT 'immediate',  -- immediate, 2_weeks, 1_month, not_available
  preferred_job_types JSONB DEFAULT '[]'::JSONB,
  preferred_locations JSONB DEFAULT '[]'::JSONB,
  expected_salary_min NUMERIC(12,2) DEFAULT 0,
  expected_salary_max NUMERIC(12,2) DEFAULT 0,
  salary_currency TEXT DEFAULT 'KES',
  cv_url          TEXT,
  cv_filename     TEXT DEFAULT '',
  portfolio_url   TEXT,
  linkedin_url    TEXT,
  is_verified_identity BOOLEAN DEFAULT FALSE,
  id_verified_at  TIMESTAMPTZ,
  identity_doc_url TEXT,
  verification_level TEXT DEFAULT 'none',  -- none, basic, verified
  is_active       BOOLEAN DEFAULT TRUE,
  is_featured     BOOLEAN DEFAULT FALSE,
  profile_views   INTEGER DEFAULT 0,
  total_applications INTEGER DEFAULT 0,
  success_rate    NUMERIC(5,2) DEFAULT 0,
  last_active_at  TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Job seeker work experience
CREATE TABLE IF NOT EXISTS public.job_seeker_experience (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seeker_id       TEXT REFERENCES public.job_seekers(id) ON DELETE CASCADE,
  company_name    TEXT NOT NULL,
  job_title       TEXT NOT NULL,
  start_date      DATE NOT NULL,
  end_date        DATE,
  is_current      BOOLEAN DEFAULT FALSE,
  description     TEXT DEFAULT '',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Job seeker references
CREATE TABLE IF NOT EXISTS public.job_seeker_references (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seeker_id       TEXT REFERENCES public.job_seekers(id) ON DELETE CASCADE,
  referee_name    TEXT NOT NULL,
  referee_title   TEXT DEFAULT '',
  referee_phone   TEXT DEFAULT '',
  referee_email   TEXT DEFAULT '',
  relationship    TEXT DEFAULT '',
  comment         TEXT DEFAULT '',
  is_verified     BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ═══════════════════════════════════════════════════════════
-- VERTICAL 3: Employers
-- ═══════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.employers (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) UNIQUE,
  company_name    TEXT NOT NULL,
  company_description TEXT DEFAULT '',
  industry        TEXT DEFAULT '',
  company_size    TEXT DEFAULT '',  -- 1-10, 11-50, 51-200, 201-500, 501+
  website         TEXT DEFAULT '',
  logo_url        TEXT,
  banner_url      TEXT,
  country_code    TEXT DEFAULT 'KE',
  city            TEXT DEFAULT '',
  address         TEXT DEFAULT '',
  contact_email   TEXT DEFAULT '',
  contact_phone   TEXT DEFAULT '',
  registration_number TEXT,
  tax_id          TEXT,
  business_license_url TEXT,
  is_verified     BOOLEAN DEFAULT FALSE,
  verified_at     TIMESTAMPTZ,
  verification_level TEXT DEFAULT 'none',  -- none, basic, verified, premium
  total_jobs_posted INTEGER DEFAULT 0,
  active_jobs     INTEGER DEFAULT 0,
  total_hires     INTEGER DEFAULT 0,
  avg_response_time_hours NUMERIC(5,1) DEFAULT 0,
  is_active       BOOLEAN DEFAULT TRUE,
  is_featured     BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ═══════════════════════════════════════════════════════════
-- Indexes
-- ═══════════════════════════════════════════════════════════

-- Vehicles
CREATE INDEX IF NOT EXISTS idx_vehicles_seller      ON public.vehicles(seller_id);
CREATE INDEX IF NOT EXISTS idx_vehicles_make_model   ON public.vehicles(make, model);
CREATE INDEX IF NOT EXISTS idx_vehicles_year         ON public.vehicles(year);
CREATE INDEX IF NOT EXISTS idx_vehicles_price        ON public.vehicles(price);
CREATE INDEX IF NOT EXISTS idx_vehicles_country      ON public.vehicles(country_code);
CREATE INDEX IF NOT EXISTS idx_vehicles_status       ON public.vehicles(moderation_status);
CREATE INDEX IF NOT EXISTS idx_vehicles_sold         ON public.vehicles(is_sold);
CREATE INDEX IF NOT EXISTS idx_vehicles_created      ON public.vehicles(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_vehicles_condition    ON public.vehicles(condition);
CREATE INDEX IF NOT EXISTS idx_vehicles_body         ON public.vehicles(body_type);
CREATE INDEX IF NOT EXISTS idx_vehicles_mileage      ON public.vehicles(mileage_km);

CREATE INDEX IF NOT EXISTS idx_vimages_vehicle       ON public.vehicle_images(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_vinspections_vehicle  ON public.vehicle_inspections(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_vinquiries_vehicle    ON public.vehicle_inquiries(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_vinquiries_buyer      ON public.vehicle_inquiries(buyer_id);

-- Job Seekers
CREATE INDEX IF NOT EXISTS idx_seekers_user          ON public.job_seekers(user_id);
CREATE INDEX IF NOT EXISTS idx_seekers_location      ON public.job_seekers(location);
CREATE INDEX IF NOT EXISTS idx_seekers_country       ON public.job_seekers(country_code);
CREATE INDEX IF NOT EXISTS idx_seekers_active        ON public.job_seekers(is_active);
CREATE INDEX IF NOT EXISTS idx_seekers_featured      ON public.job_seekers(is_featured);
CREATE INDEX IF NOT EXISTS idx_seekers_availability  ON public.job_seekers(availability);
CREATE INDEX IF NOT EXISTS idx_seekers_created       ON public.job_seekers(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_exp_seeker            ON public.job_seeker_experience(seeker_id);
CREATE INDEX IF NOT EXISTS idx_refs_seeker           ON public.job_seeker_references(seeker_id);

-- Employers
CREATE INDEX IF NOT EXISTS idx_employers_user        ON public.employers(user_id);
CREATE INDEX IF NOT EXISTS idx_employers_industry    ON public.employers(industry);
CREATE INDEX IF NOT EXISTS idx_employers_country     ON public.employers(country_code);
CREATE INDEX IF NOT EXISTS idx_employers_verified    ON public.employers(is_verified);
CREATE INDEX IF NOT EXISTS idx_employers_active      ON public.employers(is_active);
CREATE INDEX IF NOT EXISTS idx_employers_featured    ON public.employers(is_featured);

-- ═══════════════════════════════════════════════════════════
-- RLS Policies
-- ═══════════════════════════════════════════════════════════

ALTER TABLE public.vehicles                ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_images          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_inspections     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_inquiries       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_seekers             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_seeker_experience   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_seeker_references   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.employers               ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read" ON public.vehicles                FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.vehicle_images          FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.vehicle_inspections     FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.vehicle_inquiries       FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.job_seekers             FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.job_seeker_experience   FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.job_seeker_references   FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.employers               FOR SELECT USING (true);

CREATE POLICY "Allow insert" ON public.vehicles                FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.vehicles                FOR UPDATE USING (true);
CREATE POLICY "Allow delete" ON public.vehicles                FOR DELETE USING (true);
CREATE POLICY "Allow insert" ON public.vehicle_images          FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.vehicle_images          FOR UPDATE USING (true);
CREATE POLICY "Allow delete" ON public.vehicle_images          FOR DELETE USING (true);
CREATE POLICY "Allow insert" ON public.vehicle_inspections     FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.vehicle_inspections     FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.vehicle_inquiries       FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.vehicle_inquiries       FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.job_seekers             FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.job_seekers             FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.job_seeker_experience   FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.job_seeker_experience   FOR UPDATE USING (true);
CREATE POLICY "Allow delete" ON public.job_seeker_experience   FOR DELETE USING (true);
CREATE POLICY "Allow insert" ON public.job_seeker_references   FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.job_seeker_references   FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.employers               FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.employers               FOR UPDATE USING (true);