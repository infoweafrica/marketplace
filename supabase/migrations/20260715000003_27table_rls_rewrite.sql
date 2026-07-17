-- ============================================================================
-- Replace the wide-open "Allow insert/update/public read" USING(true)
-- template with real per-row checks, on every table it was confirmed (by
-- grepping every .sql file in this repo) to still be sitting on with no
-- stricter policy ever added anywhere else. RLS_HARDENING.sql already
-- covered 35 other tables with this same template; these 27 were never
-- touched by that file at all.
--
-- IMPORTANT — this migration cannot be verified as already applied by
-- anyone working from this repo alone (no service-role/DB credentials
-- available to the assistant). Run the verification block at the bottom of
-- this file after applying, and treat this as unconfirmed until you see
-- that output.
--
-- Ownership for each table below was read directly from its own CREATE
-- TABLE statement (supabase_schema_admin_roles.sql, supabase_schema_
-- verticals.sql, supabase_schema_jobs.sql, supabase_schema_notifications.sql,
-- supabase_schema_payments.sql, and the three 20260529* migrations) and
-- cross-checked against how lib/ actually reads/writes each table, so
-- these aren't guesses — see the per-table comments for the reasoning.
-- ============================================================================

-- ============================================================================
-- Prerequisite: every policy below calls public.current_uid()/public.is_admin(),
-- which (same landmine as admin_roles above) were only ever defined in the
-- loose supabase_schema_RLS_HARDENING.sql reference file, never in an actual
-- applied migration — this file would fail on its first CREATE POLICY
-- without them. current_uid() reads the JWT 'sub' claim as text directly
-- rather than going through auth.uid()'s ::uuid cast, which errors on
-- Firebase's non-UUID user ids.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.current_uid() RETURNS TEXT
LANGUAGE sql STABLE
AS $sql$
  SELECT NULLIF(auth.jwt()->>'sub', '');
$sql$;

CREATE OR REPLACE FUNCTION public.is_admin() RETURNS BOOLEAN
LANGUAGE sql STABLE
AS $sql$
  SELECT COALESCE((auth.jwt()->>'admin')::boolean, false);
$sql$;

-- ============================================================================
-- 0. Make sure RLS is actually switched on for all 27 — a policy sitting on
-- a table with RLS disabled is inert, and CREATE POLICY doesn't imply this.
-- ============================================================================

DO $$
BEGIN
  IF to_regclass('public.admin_roles') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.admin_roles ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.admin_users') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.admin_users ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.admin_activity_log') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.admin_activity_log ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.admin_notification_settings') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.admin_notification_settings ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.category_specifications') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.category_specifications ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.device_fingerprints') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.device_fingerprints ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.employers') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.employers ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.escrow_transactions') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.escrow_transactions ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.financial_ledger') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.financial_ledger ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_applications') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.job_applications ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_posts') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.job_posts ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_seeker_experience') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.job_seeker_experience ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_seeker_references') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.job_seeker_references ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_seekers') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.job_seekers ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.merchant_subscriptions') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.merchant_subscriptions ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.notification_preferences') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.notifications') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.payment_audit_log') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.payment_audit_log ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.payment_reports') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.payment_reports ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.payment_security') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.payment_security ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.price_deviation_flags') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.price_deviation_flags ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.pricing_config') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.pricing_config ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.saved_alerts') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.saved_alerts ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.spam_velocity_log') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.spam_velocity_log ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.vehicle_images') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.vehicle_images ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.vehicle_inquiries') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.vehicle_inquiries ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.vehicle_inspections') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.vehicle_inspections ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.vehicles') IS NOT NULL THEN
    EXECUTE $sql$ALTER TABLE public.vehicles ENABLE ROW LEVEL SECURITY$sql$;
  END IF;
END $$;

-- ============================================================================
-- 1. ADMIN-ONLY, ZERO CLIENT ACCESS
-- ============================================================================
-- admin_roles / admin_users / admin_activity_log / admin_notification_settings:
-- these are the admin panel's own accounts (admin_users.password_hash is in
-- here) and audit trail — never meant to be reachable by any Firebase-
-- authenticated marketplace user, only the admin app (which authenticates
-- via is_admin()'s custom claim).

DO $$
BEGIN
  IF to_regclass('public.admin_roles') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.admin_roles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.admin_roles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.admin_roles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "admin_roles_admin_only" ON public.admin_roles$sql$;
    EXECUTE $sql$CREATE POLICY "admin_roles_admin_only" ON public.admin_roles FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.admin_users') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.admin_users$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.admin_users$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.admin_users$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "admin_users_admin_only" ON public.admin_users$sql$;
    EXECUTE $sql$CREATE POLICY "admin_users_admin_only" ON public.admin_users FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.admin_activity_log') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.admin_activity_log$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.admin_activity_log$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "admin_activity_log_admin_only" ON public.admin_activity_log$sql$;
    EXECUTE $sql$CREATE POLICY "admin_activity_log_admin_only" ON public.admin_activity_log FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.admin_notification_settings') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.admin_notification_settings$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.admin_notification_settings$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.admin_notification_settings$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "admin_notification_settings_admin_only" ON public.admin_notification_settings$sql$;
    EXECUTE $sql$CREATE POLICY "admin_notification_settings_admin_only" ON public.admin_notification_settings FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

-- device_fingerprints / spam_velocity_log / price_deviation_flags: confirmed
-- via grep that nothing in lib/ (outside the admin fraud-scrubber screen)
-- ever reads or writes these — fraud-detection internals with a genuine
-- user_id/seller_id column, but exposing them to that user would let them
-- see exactly what's being tracked about them and game the detector.

DO $$
BEGIN
  IF to_regclass('public.device_fingerprints') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.device_fingerprints$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.device_fingerprints$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "device_fingerprints_admin_only" ON public.device_fingerprints$sql$;
    EXECUTE $sql$CREATE POLICY "device_fingerprints_admin_only" ON public.device_fingerprints FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.spam_velocity_log') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.spam_velocity_log$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.spam_velocity_log$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.spam_velocity_log$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "spam_velocity_log_admin_only" ON public.spam_velocity_log$sql$;
    EXECUTE $sql$CREATE POLICY "spam_velocity_log_admin_only" ON public.spam_velocity_log FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.price_deviation_flags') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.price_deviation_flags$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.price_deviation_flags$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.price_deviation_flags$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "price_deviation_flags_admin_only" ON public.price_deviation_flags$sql$;
    EXECUTE $sql$CREATE POLICY "price_deviation_flags_admin_only" ON public.price_deviation_flags FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

-- payment_security / payment_audit_log / payment_reports: admin-only fraud
-- review and financial reporting tools, keyed by admin_users.id (not a
-- marketplace user's own id) — no legitimate client-side reader.

DO $$
BEGIN
  IF to_regclass('public.payment_security') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.payment_security$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.payment_security$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.payment_security$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "payment_security_admin_only" ON public.payment_security$sql$;
    EXECUTE $sql$CREATE POLICY "payment_security_admin_only" ON public.payment_security FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.payment_audit_log') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.payment_audit_log$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.payment_audit_log$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "payment_audit_log_admin_only" ON public.payment_audit_log$sql$;
    EXECUTE $sql$CREATE POLICY "payment_audit_log_admin_only" ON public.payment_audit_log FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.payment_reports') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.payment_reports$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.payment_reports$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "payment_reports_admin_only" ON public.payment_reports$sql$;
    EXECUTE $sql$CREATE POLICY "payment_reports_admin_only" ON public.payment_reports FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

-- financial_ledger: per-user rows (user_id), but this is the authoritative
-- tax/VAT ledger — the owning user gets read-only visibility into their own
-- transactions, everything else (insert/update, i.e. actually recording a
-- transaction) is admin/backend only. The app never writes this table from
-- the client (confirmed: no lib/ references at all), so there is no
-- existing client-insert flow to preserve here.

DO $$
BEGIN
  IF to_regclass('public.financial_ledger') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.financial_ledger$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.financial_ledger$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.financial_ledger$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "financial_ledger_owner_read" ON public.financial_ledger$sql$;
    EXECUTE $sql$CREATE POLICY "financial_ledger_owner_read" ON public.financial_ledger FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "financial_ledger_admin_write" ON public.financial_ledger$sql$;
    EXECUTE $sql$CREATE POLICY "financial_ledger_admin_write" ON public.financial_ledger FOR INSERT TO authenticated
  WITH CHECK (public.is_admin())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "financial_ledger_admin_update" ON public.financial_ledger$sql$;
    EXECUTE $sql$CREATE POLICY "financial_ledger_admin_update" ON public.financial_ledger FOR UPDATE TO authenticated
  USING (public.is_admin())$sql$;
  END IF;
END $$;

-- ============================================================================
-- 2. OWNER-ONLY, NO PUBLIC READ
-- ============================================================================

DO $$
BEGIN
  IF to_regclass('public.saved_alerts') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.saved_alerts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.saved_alerts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.saved_alerts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow delete" ON public.saved_alerts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "saved_alerts_owner_all" ON public.saved_alerts$sql$;
    EXECUTE $sql$CREATE POLICY "saved_alerts_owner_all" ON public.saved_alerts FOR ALL TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())
  WITH CHECK (user_id = public.current_uid())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.notification_preferences') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.notification_preferences$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.notification_preferences$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.notification_preferences$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "notification_prefs_owner_all" ON public.notification_preferences$sql$;
    EXECUTE $sql$CREATE POLICY "notification_prefs_owner_all" ON public.notification_preferences FOR ALL TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())
  WITH CHECK (user_id = public.current_uid())$sql$;
  END IF;
END $$;

-- notifications: the recipient (user_id) should be the only one who can
-- read/mark-read their own feed, but INSERT has to stay open to any
-- authenticated user — the whole point of this table is one user's action
-- (a message, an order update, an admin notice) notifying a *different*
-- user, so a strict "user_id = current_uid()" WITH CHECK would break every
-- legitimate notify-the-other-party flow in the app. This is a real
-- trade-off, not an oversight: it caps the blast radius to spamming
-- someone's notification feed (no data exfiltration, no financial impact),
-- which is a large improvement over the previous fully-open read/update.

DO $$
BEGIN
  IF to_regclass('public.notifications') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.notifications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.notifications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.notifications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "notifications_owner_read" ON public.notifications$sql$;
    EXECUTE $sql$CREATE POLICY "notifications_owner_read" ON public.notifications FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "notifications_owner_update" ON public.notifications$sql$;
    EXECUTE $sql$CREATE POLICY "notifications_owner_update" ON public.notifications FOR UPDATE TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "notifications_any_insert" ON public.notifications$sql$;
    EXECUTE $sql$CREATE POLICY "notifications_any_insert" ON public.notifications FOR INSERT TO authenticated
  WITH CHECK (true)$sql$;
  END IF;
END $$;

-- ============================================================================
-- 3. PUBLIC MARKETPLACE DIRECTORY DATA — public SELECT (matches how
-- products/vehicles/reviews already work elsewhere in this app), owner
-- INSERT/UPDATE, admin override for moderation.
-- ============================================================================

DO $$
BEGIN
  IF to_regclass('public.job_posts') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_posts_public_read" ON public.job_posts$sql$;
    EXECUTE $sql$CREATE POLICY "job_posts_public_read" ON public.job_posts FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_posts_owner_insert" ON public.job_posts$sql$;
    EXECUTE $sql$CREATE POLICY "job_posts_owner_insert" ON public.job_posts FOR INSERT TO authenticated
  WITH CHECK (employer_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_posts_owner_update" ON public.job_posts$sql$;
    EXECUTE $sql$CREATE POLICY "job_posts_owner_update" ON public.job_posts FOR UPDATE TO authenticated
  USING (employer_id = public.current_uid() OR public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_seekers') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.job_seekers$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.job_seekers$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.job_seekers$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_seekers_public_read" ON public.job_seekers$sql$;
    EXECUTE $sql$CREATE POLICY "job_seekers_public_read" ON public.job_seekers FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_seekers_owner_insert" ON public.job_seekers$sql$;
    EXECUTE $sql$CREATE POLICY "job_seekers_owner_insert" ON public.job_seekers FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_seekers_owner_update" ON public.job_seekers$sql$;
    EXECUTE $sql$CREATE POLICY "job_seekers_owner_update" ON public.job_seekers FOR UPDATE TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.employers') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.employers$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.employers$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.employers$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "employers_public_read" ON public.employers$sql$;
    EXECUTE $sql$CREATE POLICY "employers_public_read" ON public.employers FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "employers_owner_insert" ON public.employers$sql$;
    EXECUTE $sql$CREATE POLICY "employers_owner_insert" ON public.employers FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "employers_owner_update" ON public.employers$sql$;
    EXECUTE $sql$CREATE POLICY "employers_owner_update" ON public.employers FOR UPDATE TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.vehicles') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.vehicles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.vehicles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.vehicles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicles_public_read" ON public.vehicles$sql$;
    EXECUTE $sql$CREATE POLICY "vehicles_public_read" ON public.vehicles FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicles_owner_insert" ON public.vehicles$sql$;
    EXECUTE $sql$CREATE POLICY "vehicles_owner_insert" ON public.vehicles FOR INSERT TO authenticated
  WITH CHECK (seller_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicles_owner_update" ON public.vehicles$sql$;
    EXECUTE $sql$CREATE POLICY "vehicles_owner_update" ON public.vehicles FOR UPDATE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.vehicle_images') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.vehicle_images$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.vehicle_images$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.vehicle_images$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicle_images_public_read" ON public.vehicle_images$sql$;
    EXECUTE $sql$CREATE POLICY "vehicle_images_public_read" ON public.vehicle_images FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicle_images_owner_write" ON public.vehicle_images$sql$;
    EXECUTE $sql$CREATE POLICY "vehicle_images_owner_write" ON public.vehicle_images FOR ALL TO authenticated
  USING (
    public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_images.vehicle_id) = public.current_uid()
  )
  WITH CHECK (
    public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_images.vehicle_id) = public.current_uid()
  )$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_seeker_experience') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.job_seeker_experience$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.job_seeker_experience$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.job_seeker_experience$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_seeker_experience_public_read" ON public.job_seeker_experience$sql$;
    EXECUTE $sql$CREATE POLICY "job_seeker_experience_public_read" ON public.job_seeker_experience FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_seeker_experience_owner_write" ON public.job_seeker_experience$sql$;
    EXECUTE $sql$CREATE POLICY "job_seeker_experience_owner_write" ON public.job_seeker_experience FOR ALL TO authenticated
  USING (
    public.is_admin()
    OR (SELECT user_id FROM public.job_seekers WHERE id = job_seeker_experience.seeker_id) = public.current_uid()
  )
  WITH CHECK (
    public.is_admin()
    OR (SELECT user_id FROM public.job_seekers WHERE id = job_seeker_experience.seeker_id) = public.current_uid()
  )$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_seeker_references') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.job_seeker_references$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.job_seeker_references$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.job_seeker_references$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_seeker_references_public_read" ON public.job_seeker_references$sql$;
    EXECUTE $sql$CREATE POLICY "job_seeker_references_public_read" ON public.job_seeker_references FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_seeker_references_owner_write" ON public.job_seeker_references$sql$;
    EXECUTE $sql$CREATE POLICY "job_seeker_references_owner_write" ON public.job_seeker_references FOR ALL TO authenticated
  USING (
    public.is_admin()
    OR (SELECT user_id FROM public.job_seekers WHERE id = job_seeker_references.seeker_id) = public.current_uid()
  )
  WITH CHECK (
    public.is_admin()
    OR (SELECT user_id FROM public.job_seekers WHERE id = job_seeker_references.seeker_id) = public.current_uid()
  )$sql$;
  END IF;
END $$;

-- category_specifications: confirmed zero references anywhere in lib/ (not
-- wired up to any listing-creation flow yet), but it hangs off products via
-- listing_id, so it inherits that table's "public can browse, only the
-- listing's own seller can edit" shape for whenever it does get wired up.

DO $$
BEGIN
  IF to_regclass('public.category_specifications') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.category_specifications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.category_specifications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.category_specifications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "category_specifications_public_read" ON public.category_specifications$sql$;
    EXECUTE $sql$CREATE POLICY "category_specifications_public_read" ON public.category_specifications FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "category_specifications_owner_write" ON public.category_specifications$sql$;
    EXECUTE $sql$CREATE POLICY "category_specifications_owner_write" ON public.category_specifications FOR ALL TO authenticated
  USING (
    public.is_admin()
    OR (SELECT seller_id FROM public.products WHERE id = category_specifications.listing_id) = public.current_uid()
  )
  WITH CHECK (
    public.is_admin()
    OR (SELECT seller_id FROM public.products WHERE id = category_specifications.listing_id) = public.current_uid()
  )$sql$;
  END IF;
END $$;

-- pricing_config: a public price list (boost/subscription tiers) — everyone
-- needs to read it to know what things cost, nobody but admin sets prices.

DO $$
BEGIN
  IF to_regclass('public.pricing_config') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.pricing_config$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.pricing_config$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.pricing_config$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "pricing_config_public_read" ON public.pricing_config$sql$;
    EXECUTE $sql$CREATE POLICY "pricing_config_public_read" ON public.pricing_config FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "pricing_config_admin_write" ON public.pricing_config$sql$;
    EXECUTE $sql$CREATE POLICY "pricing_config_admin_write" ON public.pricing_config FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

-- ============================================================================
-- 4. TWO-PARTY TABLES — both sides of the interaction can see/act on their
-- own rows, nobody else can.
-- ============================================================================

DO $$
BEGIN
  IF to_regclass('public.vehicle_inquiries') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.vehicle_inquiries$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.vehicle_inquiries$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.vehicle_inquiries$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicle_inquiries_parties_read" ON public.vehicle_inquiries$sql$;
    EXECUTE $sql$CREATE POLICY "vehicle_inquiries_parties_read" ON public.vehicle_inquiries FOR SELECT TO authenticated
  USING (
    buyer_id = public.current_uid()
    OR public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_inquiries.vehicle_id) = public.current_uid()
  )$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicle_inquiries_buyer_insert" ON public.vehicle_inquiries$sql$;
    EXECUTE $sql$CREATE POLICY "vehicle_inquiries_buyer_insert" ON public.vehicle_inquiries FOR INSERT TO authenticated
  WITH CHECK (buyer_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicle_inquiries_seller_update" ON public.vehicle_inquiries$sql$;
    EXECUTE $sql$CREATE POLICY "vehicle_inquiries_seller_update" ON public.vehicle_inquiries FOR UPDATE TO authenticated
  USING (
    public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_inquiries.vehicle_id) = public.current_uid()
  )$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_applications') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_applications_parties_read" ON public.job_applications$sql$;
    EXECUTE $sql$CREATE POLICY "job_applications_parties_read" ON public.job_applications FOR SELECT TO authenticated
  USING (
    applicant_id = public.current_uid()
    OR public.is_admin()
    OR (SELECT employer_id FROM public.job_posts WHERE id = job_applications.job_id) = public.current_uid()
  )$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_applications_applicant_insert" ON public.job_applications$sql$;
    EXECUTE $sql$CREATE POLICY "job_applications_applicant_insert" ON public.job_applications FOR INSERT TO authenticated
  WITH CHECK (applicant_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_applications_employer_update" ON public.job_applications$sql$;
    EXECUTE $sql$CREATE POLICY "job_applications_employer_update" ON public.job_applications FOR UPDATE TO authenticated
  USING (
    public.is_admin()
    OR (SELECT employer_id FROM public.job_posts WHERE id = job_applications.job_id) = public.current_uid()
  )$sql$;
  END IF;
END $$;

-- escrow_transactions: buyer_id/seller_id are the two parties. NOTE — the
-- app currently updates escrow status directly from the client
-- (lib/.../escrow/presentation/providers/escrow_provider.dart calls
-- _db.update('escrow_transactions', ...) itself for fundsHeld/delivered/
-- confirmed/completed transitions), so restricting UPDATE to admin-only
-- would break the feature outright. This keeps the same trust level the
-- app already relies on — a party to the transaction can update it — but
-- turns it from "anyone at all" into "a genuine party to this escrow",
-- which is a real improvement even though full state-machine validation
-- would need a Postgres trigger/function to do properly.

DO $$
BEGIN
  IF to_regclass('public.escrow_transactions') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.escrow_transactions$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.escrow_transactions$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.escrow_transactions$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "escrow_parties_read" ON public.escrow_transactions$sql$;
    EXECUTE $sql$CREATE POLICY "escrow_parties_read" ON public.escrow_transactions FOR SELECT TO authenticated
  USING (buyer_id = public.current_uid() OR seller_id = public.current_uid() OR public.is_admin())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "escrow_buyer_insert" ON public.escrow_transactions$sql$;
    EXECUTE $sql$CREATE POLICY "escrow_buyer_insert" ON public.escrow_transactions FOR INSERT TO authenticated
  WITH CHECK (buyer_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "escrow_parties_update" ON public.escrow_transactions$sql$;
    EXECUTE $sql$CREATE POLICY "escrow_parties_update" ON public.escrow_transactions FOR UPDATE TO authenticated
  USING (buyer_id = public.current_uid() OR seller_id = public.current_uid() OR public.is_admin())$sql$;
  END IF;
END $$;

-- vehicle_inspections: inspector_id is an authorized inspector (admin-side
-- role in practice, per the "inspector_name" free-text column — there's no
-- inspector self-service flow in lib/), the vehicle's owner just needs to
-- be able to view the report once it exists.

DO $$
BEGIN
  IF to_regclass('public.vehicle_inspections') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.vehicle_inspections$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.vehicle_inspections$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.vehicle_inspections$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicle_inspections_read" ON public.vehicle_inspections$sql$;
    EXECUTE $sql$CREATE POLICY "vehicle_inspections_read" ON public.vehicle_inspections FOR SELECT TO authenticated
  USING (
    public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_inspections.vehicle_id) = public.current_uid()
  )$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "vehicle_inspections_admin_write" ON public.vehicle_inspections$sql$;
    EXECUTE $sql$CREATE POLICY "vehicle_inspections_admin_write" ON public.vehicle_inspections FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin())$sql$;
  END IF;
END $$;

-- merchant_subscriptions: the app inserts these directly from the client
-- (lib/.../boost/data/monetization_repository.dart) after a payment
-- confirmation, so — same as escrow above — owner-write has to stay to
-- avoid breaking the feature; this still moves it from open-to-everyone to
-- open-to-the-actual-subscriber.

DO $$
BEGIN
  IF to_regclass('public.merchant_subscriptions') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.merchant_subscriptions$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.merchant_subscriptions$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.merchant_subscriptions$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "merchant_subscriptions_owner_all" ON public.merchant_subscriptions$sql$;
    EXECUTE $sql$CREATE POLICY "merchant_subscriptions_owner_all" ON public.merchant_subscriptions FOR ALL TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())
  WITH CHECK (user_id = public.current_uid())$sql$;
  END IF;
END $$;

-- ============================================================================
-- 5. DEFENSIVE: job_seeker_profiles' unexplained "Allow insert"/"Allow
-- update"/"Allow public read" trio reported live but absent from every
-- committed .sql file in this repo. These DROPs are harmless no-ops if
-- those exact names don't exist; included so this migration actually
-- removes them if they really are there under this literal name.
-- ============================================================================

DO $$
BEGIN
  IF to_regclass('public.job_seeker_profiles') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.job_seeker_profiles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.job_seeker_profiles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.job_seeker_profiles$sql$;
  END IF;
END $$;

-- ============================================================================
-- VERIFY — run after applying. Expect: zero rows with qual = 'true' or
-- qual IS NULL among these 27 tables (except the deliberate public-read
-- ones above, which will show qual = 'true' by design — that's correct,
-- not a leftover).
-- ============================================================================
-- SELECT tablename, policyname, cmd, qual
-- FROM pg_policies
-- WHERE tablename IN (
--   'admin_roles','admin_users','admin_activity_log','admin_notification_settings',
--   'category_specifications','device_fingerprints','employers','escrow_transactions',
--   'financial_ledger','job_applications','job_posts','job_seeker_experience',
--   'job_seeker_references','job_seekers','merchant_subscriptions',
--   'notification_preferences','notifications','payment_audit_log','payment_reports',
--   'payment_security','price_deviation_flags','pricing_config','saved_alerts',
--   'spam_velocity_log','vehicle_images','vehicle_inquiries','vehicle_inspections','vehicles'
-- )
-- ORDER BY tablename, policyname;
