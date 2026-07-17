-- ============================================================
-- WeAfrica Marketplace — Multi-Role System
-- Users can have many roles: buyer, seller, job_seeker, employer,
-- service_provider, vehicle_seller, driver, creator, admin
-- ============================================================

-- ─── User Roles (many-to-many) ──────────────────────────────
CREATE TABLE IF NOT EXISTS public.user_roles (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  role            TEXT NOT NULL, -- buyer, seller, job_seeker, employer, service_provider, vehicle_seller, driver, creator, admin
  status          TEXT DEFAULT 'active', -- active, suspended, pending_verification
  verified_at     TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, role)
);

CREATE INDEX idx_user_roles_user ON public.user_roles(user_id);
CREATE INDEX idx_user_roles_role ON public.user_roles(role);

-- ─── Migrate existing roles to user_roles ───────────────────
INSERT INTO public.user_roles (user_id, role, status, verified_at)
SELECT id, role, 
  CASE WHEN suspended = true THEN 'suspended' ELSE 'active' END,
  CASE WHEN is_verified = true THEN now() ELSE NULL END
FROM public.users
WHERE role IS NOT NULL AND role != 'buyer'
ON CONFLICT (user_id, role) DO NOTHING;

-- Ensure every user has buyer role
INSERT INTO public.user_roles (user_id, role, status)
SELECT id, 'buyer', 'active'
FROM public.users
ON CONFLICT (user_id, role) DO NOTHING;

-- ─── Role Profiles (one profile per role per user) ──────────
-- Seller profile (extends users table's seller fields)
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS shop_name TEXT DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_type TEXT DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS payout_method TEXT DEFAULT '';

-- Service provider profiles
CREATE TABLE IF NOT EXISTS public.service_profiles (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) ON DELETE CASCADE UNIQUE,
  service_type    TEXT NOT NULL, -- plumber, electrician, cleaner, mechanic, photographer, driver_service, builder, designer, tutor, etc.
  business_name   TEXT DEFAULT '',
  description     TEXT DEFAULT '',
  hourly_rate     NUMERIC(12,2),
  daily_rate      NUMERIC(12,2),
  currency        TEXT DEFAULT 'KES',
  location        TEXT DEFAULT '',
  country_code    TEXT DEFAULT 'KE',
  city            TEXT DEFAULT '',
  availability    TEXT DEFAULT 'weekdays', -- weekdays, weekends, always, by_appointment
  experience_years INTEGER DEFAULT 0,
  certifications  JSONB DEFAULT '[]'::JSONB,
  photo_url       TEXT,
  portfolio_urls  JSONB DEFAULT '[]'::JSONB,
  is_verified     BOOLEAN DEFAULT FALSE,
  is_active       BOOLEAN DEFAULT TRUE,
  rating          NUMERIC(3,2) DEFAULT 0,
  completed_jobs  INTEGER DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Service listings (specific services offered)
CREATE TABLE IF NOT EXISTS public.service_listings (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  provider_id     TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  profile_id      TEXT REFERENCES public.service_profiles(id),
  title           TEXT NOT NULL,
  description     TEXT DEFAULT '',
  price           NUMERIC(12,2) NOT NULL,
  price_type      TEXT DEFAULT 'fixed', -- fixed, hourly, daily, negotiable
  currency        TEXT DEFAULT 'KES',
  category        TEXT DEFAULT '',
  location        TEXT DEFAULT '',
  country_code    TEXT DEFAULT 'KE',
  image_urls      JSONB DEFAULT '[]'::JSONB,
  is_active       BOOLEAN DEFAULT TRUE,
  moderation_status TEXT DEFAULT 'pending',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Service bookings
CREATE TABLE IF NOT EXISTS public.service_bookings (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  listing_id      TEXT REFERENCES public.service_listings(id),
  provider_id     TEXT REFERENCES public.users(id),
  customer_id     TEXT REFERENCES public.users(id),
  status          TEXT DEFAULT 'pending', -- pending, confirmed, in_progress, completed, cancelled, disputed
  scheduled_date  DATE,
  scheduled_time  TIME,
  price           NUMERIC(12,2),
  currency        TEXT DEFAULT 'KES',
  customer_notes  TEXT DEFAULT '',
  provider_notes  TEXT DEFAULT '',
  rating          NUMERIC(3,2),
  review          TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Driver Documents ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.driver_documents (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  driver_id       TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  document_type   TEXT NOT NULL, -- drivers_license, national_id, vehicle_registration, insurance, permit
  document_url    TEXT NOT NULL,
  document_number TEXT DEFAULT '',
  expiry_date     DATE,
  is_verified     BOOLEAN DEFAULT FALSE,
  verified_at     TIMESTAMPTZ,
  verified_by     TEXT REFERENCES public.users(id),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_driver_docs_user ON public.driver_documents(driver_id);

-- ─── Progressive Verification Levels ────────────────────────
CREATE TABLE IF NOT EXISTS public.verification_levels (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  level_number    INTEGER NOT NULL UNIQUE, -- 0-4
  level_name      TEXT NOT NULL, -- Basic, Phone Verified, ID Verified, Business Verified, Premium Trusted
  display_name    TEXT NOT NULL,
  description     TEXT DEFAULT '',
  requirements    JSONB DEFAULT '[]'::JSONB, -- list of required verifications
  benefits        JSONB DEFAULT '[]'::JSONB, -- list of unlocked features
  max_listings    INTEGER DEFAULT 10,
  max_daily_orders INTEGER DEFAULT 0,
  payout_threshold NUMERIC(12,2) DEFAULT 0,
  can_feature     BOOLEAN DEFAULT FALSE,
  can_go_live     BOOLEAN DEFAULT FALSE,
  can_boost       BOOLEAN DEFAULT FALSE,
  commission_discount_pct NUMERIC(5,2) DEFAULT 0,
  icon_emoji      TEXT DEFAULT '🆕',
  badge_color     TEXT DEFAULT '#9E9E9E',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed verification levels
INSERT INTO public.verification_levels (level_number, level_name, display_name, description, requirements, benefits, max_listings, max_daily_orders, payout_threshold, can_feature, can_go_live, can_boost, commission_discount_pct, icon_emoji, badge_color) VALUES
  (0, 'basic',           '🆕 New User',        'Basic account created',            '["phone"]',                                           '["browse","buy","chat"]',                            10,   5,    0,      false, false, false, 0,  '🆕', '#9E9E9E'),
  (1, 'phone_verified',  '📱 Phone Verified',  'Phone number verified',            '["phone_verified"]',                                   '["browse","buy","chat","create_listing"]',            50,  20,   5000,   false, false, false, 0,  '📱', '#4CAF50'),
  (2, 'id_verified',     '🛡️ ID Verified',     'Government ID verified',           '["phone_verified","government_id","selfie"]',          '["all_basic","payouts","featured","boost"]',          200, 50,  10000,  true,  false, true,  5,  '🛡️', '#2196F3'),
  (3, 'business_verified','🏢 Business Verified','Business registration verified',  '["id_verified","business_certificate","address"]',     '["all_verified","live_selling","storefront","badge"]',500, 100, 50000,  true,  true,  true,  10, '🏢', '#FF9800'),
  (4, 'premium_trusted', '💎 Premium Trusted',  'Full verification + track record', '["business_verified","sales_history","community_trust"]','["all_premium","priority_support","unlimited"]',       9999,200,100000, true,  true,  true,  15, '💎', '#9C27B0')
ON CONFLICT (level_number) DO NOTHING;

-- Add verification level to users
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS verification_level INTEGER DEFAULT 0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS verification_level_updated_at TIMESTAMPTZ;

-- ─── Creator Followers ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.creator_followers (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  creator_id      TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  follower_id     TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(creator_id, follower_id)
);

CREATE INDEX idx_creator_followers ON public.creator_followers(creator_id);

-- ─── Role Approval Queue (for admin to approve role requests) ─
CREATE TABLE IF NOT EXISTS public.role_approval_queue (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  requested_role  TEXT NOT NULL,
  status          TEXT DEFAULT 'pending', -- pending, approved, rejected
  admin_notes     TEXT DEFAULT '',
  reviewed_by     TEXT REFERENCES public.users(id),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  reviewed_at     TIMESTAMPTZ
);

CREATE INDEX idx_role_approval ON public.role_approval_queue(status);