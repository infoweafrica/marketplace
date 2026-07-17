-- ============================================================
-- WeAfrica Marketplace — Admin Roles & Permissions
-- Run in Supabase SQL Editor AFTER supabase_fix_fk.sql
-- ============================================================

-- ─── Admin Roles ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.admin_roles (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  name            TEXT NOT NULL UNIQUE,  -- superadmin, admin, moderator, marketer, accounts, support, analyst
  display_name    TEXT NOT NULL,
  description     TEXT DEFAULT '',
  permissions     JSONB DEFAULT '[]'::JSONB,
  level           INTEGER DEFAULT 1,  -- higher = more power
  is_active       BOOLEAN DEFAULT TRUE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed admin roles
INSERT INTO public.admin_roles (name, display_name, description, permissions, level) VALUES
('superadmin', 'Super Admin', 'Full unrestricted access. Can manage all admins.', 
  '["all"]'::JSONB, 100),
('admin', 'Administrator', 'Full platform management except admin user management.',
  '["dashboard","users","sellers","products","orders","payments","vehicles","jobs","job_seekers","employers","ads","promotions","coupons","revenue","subscriptions","moderation","drivers","analytics"]'::JSONB, 90),
('moderator', 'Moderator', 'Content moderation. Review listings, users, and reports.',
  '["dashboard","products","vehicles","jobs","moderation"]'::JSONB, 50),
('marketer', 'Marketer', 'Manage ads, promotions, coupons, and campaigns.',
  '["dashboard","ads","promotions","coupons","analytics"]'::JSONB, 40),
('accounts', 'Account Manager', 'Handle revenue, payouts, subscriptions, and finances.',
  '["dashboard","revenue","subscriptions","orders","payments","sellers"]'::JSONB, 45),
('support', 'Support Agent', 'Help users. View disputes, orders, and user info.',
  '["dashboard","users","sellers","orders","payments","moderation"]'::JSONB, 30),
('analyst', 'Analyst', 'View-only analytics and reporting access.',
  '["dashboard","analytics"]'::JSONB, 20)
ON CONFLICT (name) DO NOTHING;

-- ─── Admin Users ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.admin_users (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  email           TEXT NOT NULL UNIQUE,
  password_hash   TEXT,
  display_name    TEXT NOT NULL,
  role            TEXT REFERENCES public.admin_roles(name) DEFAULT 'admin',
  phone_number    TEXT,
  avatar_url      TEXT,
  country_code    TEXT DEFAULT 'KE',
  is_active       BOOLEAN DEFAULT TRUE,
  last_login_at   TIMESTAMPTZ,
  last_login_ip   TEXT,
  login_count     INTEGER DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Seed admin users (passwords: 111111)
-- In production, use proper password hashing (bcrypt/scrypt)
INSERT INTO public.admin_users (id, email, display_name, role, phone_number, country_code, is_active) VALUES
('admin-01', 'wawabtz@gmail.com', 'Wawa Admin', 'superadmin', '+265888000001', 'MW', true),
('admin-02', 'marketer@weafrica.app', 'Sarah Banda', 'marketer', '+265888000002', 'MW', true),
('admin-03', 'accounts@weafrica.app', 'Peter Mwale', 'accounts', '+265888000003', 'MW', true),
('admin-04', 'moderator@weafrica.app', 'Grace Phiri', 'moderator', '+265888000004', 'MW', true),
('admin-05', 'support@weafrica.app', 'James Chirwa', 'support', '+265888000005', 'MW', true),
('admin-06', 'analyst@weafrica.app', 'Faith Nkhoma', 'analyst', '+265888000006', 'MW', true)
ON CONFLICT (id) DO NOTHING;

-- ─── Admin Activity Log ──────────────────────────────────
CREATE TABLE IF NOT EXISTS public.admin_activity_log (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  admin_id        TEXT REFERENCES public.admin_users(id),
  admin_email     TEXT DEFAULT '',
  action          TEXT NOT NULL,  -- login, logout, approve_product, reject_product, suspend_user, etc.
  entity_type     TEXT,  -- product, user, order, vehicle, job, etc.
  entity_id       TEXT,
  details         JSONB DEFAULT '{}'::JSONB,
  ip_address      TEXT,
  user_agent      TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Admin Notification Settings ─────────────────────────
CREATE TABLE IF NOT EXISTS public.admin_notification_settings (
  admin_id        TEXT PRIMARY KEY REFERENCES public.admin_users(id),
  email_alerts     BOOLEAN DEFAULT TRUE,
  push_alerts      BOOLEAN DEFAULT TRUE,
  daily_digest     BOOLEAN DEFAULT TRUE,
  weekly_report    BOOLEAN DEFAULT FALSE,
  moderation_alerts BOOLEAN DEFAULT TRUE,
  revenue_alerts   BOOLEAN DEFAULT TRUE,
  updated_at       TIMESTAMPTZ DEFAULT NOW()
);

-- Seed notification settings for all admins
INSERT INTO public.admin_notification_settings (admin_id)
SELECT id FROM public.admin_users
ON CONFLICT (admin_id) DO NOTHING;

-- ─── Indexes ─────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_admin_roles_name     ON public.admin_roles(name);
CREATE INDEX IF NOT EXISTS idx_admin_users_email    ON public.admin_users(email);
CREATE INDEX IF NOT EXISTS idx_admin_users_role     ON public.admin_users(role);
CREATE INDEX IF NOT EXISTS idx_admin_users_active   ON public.admin_users(is_active);
CREATE INDEX IF NOT EXISTS idx_admin_log_admin      ON public.admin_activity_log(admin_id);
CREATE INDEX IF NOT EXISTS idx_admin_log_action     ON public.admin_activity_log(action);
CREATE INDEX IF NOT EXISTS idx_admin_log_created    ON public.admin_activity_log(created_at DESC);

-- ─── RLS Policies ───────────────────────────────────────
ALTER TABLE public.admin_roles               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_users               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_activity_log        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_notification_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read" ON public.admin_roles               FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.admin_users               FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.admin_activity_log        FOR SELECT USING (true);
CREATE POLICY "Allow public read" ON public.admin_notification_settings FOR SELECT USING (true);

CREATE POLICY "Allow insert" ON public.admin_roles               FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.admin_roles               FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.admin_users               FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.admin_users               FOR UPDATE USING (true);
CREATE POLICY "Allow insert" ON public.admin_activity_log        FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow insert" ON public.admin_notification_settings FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update" ON public.admin_notification_settings FOR UPDATE USING (true);

-- ─── Function: Log admin activity ────────────────────────
CREATE OR REPLACE FUNCTION public.log_admin_activity(
  p_admin_id TEXT,
  p_admin_email TEXT,
  p_action TEXT,
  p_entity_type TEXT DEFAULT NULL,
  p_entity_id TEXT DEFAULT NULL,
  p_details JSONB DEFAULT '{}'::JSONB
)
RETURNS void AS $$
BEGIN
  INSERT INTO public.admin_activity_log (admin_id, admin_email, action, entity_type, entity_id, details)
  VALUES (p_admin_id, p_admin_email, p_action, p_entity_type, p_entity_id, p_details);
END;
$$ LANGUAGE plpgsql;

-- ─── View: Admin summary ─────────────────────────────────
CREATE OR REPLACE VIEW public.admin_users_summary AS
SELECT
  au.id,
  au.email,
  au.display_name,
  au.role,
  ar.display_name AS role_name,
  ar.level AS role_level,
  au.is_active,
  au.last_login_at,
  au.login_count,
  (SELECT COUNT(*) FROM public.admin_activity_log WHERE admin_id = au.id) AS total_actions,
  (SELECT COUNT(*) FROM public.admin_activity_log WHERE admin_id = au.id AND created_at > NOW() - INTERVAL '24 hours') AS actions_24h
FROM public.admin_users au
LEFT JOIN public.admin_roles ar ON au.role = ar.name
ORDER BY ar.level DESC;