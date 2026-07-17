-- ============================================================
-- WeAfrica Marketplace — Notifications Schema
-- Run in Supabase SQL Editor after the main schema
-- ============================================================

-- ─── Notifications table ──────────────────────────────────
CREATE TABLE IF NOT EXISTS public.notifications (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT NOT NULL,
  title           TEXT NOT NULL,
  body            TEXT DEFAULT '',
  type            TEXT DEFAULT 'info',
  category        TEXT DEFAULT 'general',
  read            BOOLEAN DEFAULT FALSE,
  action_id       TEXT,
  action_type     TEXT,
  metadata        JSONB DEFAULT '{}'::JSONB,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Notification preferences table ───────────────────────
CREATE TABLE IF NOT EXISTS public.notification_preferences (
  user_id             TEXT PRIMARY KEY REFERENCES public.users(id),
  push_enabled        BOOLEAN DEFAULT TRUE,
  email_enabled       BOOLEAN DEFAULT FALSE,
  order_updates       BOOLEAN DEFAULT TRUE,
  product_alerts      BOOLEAN DEFAULT TRUE,
  message_alerts      BOOLEAN DEFAULT TRUE,
  job_alerts          BOOLEAN DEFAULT TRUE,
  marketing           BOOLEAN DEFAULT FALSE,
  updated_at          TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Indexes ──────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_notifs_user     ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifs_read     ON public.notifications(read);
CREATE INDEX IF NOT EXISTS idx_notifs_type     ON public.notifications(type);
CREATE INDEX IF NOT EXISTS idx_notifs_created  ON public.notifications(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifs_category ON public.notifications(category);

-- ─── RLS Policies ────────────────────────────────────────
ALTER TABLE public.notifications             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_preferences  ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read"   ON public.notifications            FOR SELECT USING (true);
CREATE POLICY "Allow public read"   ON public.notification_preferences FOR SELECT USING (true);
CREATE POLICY "Allow insert"        ON public.notifications            FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update"        ON public.notifications            FOR UPDATE USING (true);
CREATE POLICY "Allow insert"        ON public.notification_preferences FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow update"        ON public.notification_preferences FOR UPDATE USING (true);