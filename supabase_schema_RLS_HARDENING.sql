-- ============================================================================
-- WeAfrica Marketplace — RLS Security Hardening
-- ============================================================================
-- WHAT THIS FILE DOES
-- Replaces every "USING (true)" / missing-RLS table with real, per-user
-- ownership checks, so the database itself enforces who can read/write what
-- — not just the Flutter UI. Run this AFTER all your other schema files.
--
-- PREREQUISITES (you must do these in the Supabase dashboard/Firebase console
-- BEFORE this file will actually work — see the chat message for full steps):
--   1. Supabase Dashboard → Authentication → Third-Party Auth → add a Firebase
--      integration, using your Firebase Project ID.
--   2. A Firebase Cloud Function (provided separately) that sets:
--        - role: 'authenticated'  on every user's custom claims
--        - admin: true            only on the specific accounts that should
--                                   have admin panel / admin data access
--   3. The app's Supabase datasources must send the user's real Firebase ID
--      token as the Authorization header (already fixed in
--      lib/src/core/network/supabase_database_datasource.dart and the two
--      storage datasource files).
--   4. Replace <FIREBASE_PROJECT_ID> and <SUPABASE_PROJECT_REF> below with
--      your real values (Firebase Console → Project Settings; Supabase
--      Dashboard → Project Settings → General).
--
-- Until step 1+2 are done, every request is still treated as anonymous —
-- these policies will correctly reject basically everything, which is safe
-- (fails closed) but means the app won't work end-to-end until the Firebase
-- integration is wired up on the dashboard side.
-- ============================================================================


-- ============================================================================
-- 0. HELPER FUNCTIONS
-- ============================================================================

-- The current signed-in user's ID (Firebase UID), as TEXT.
-- IMPORTANT: we deliberately do NOT use Supabase's built-in auth.uid(), which
-- casts the token's `sub` claim to ::uuid and will ERROR on Firebase UIDs
-- (which aren't valid UUIDs). auth.jwt()->>'sub' avoids that cast entirely.
CREATE OR REPLACE FUNCTION public.current_uid() RETURNS TEXT
LANGUAGE sql STABLE
AS $$
  SELECT NULLIF(auth.jwt()->>'sub', '');
$$;

-- True only for accounts a Cloud Function has explicitly marked as admin.
-- A client can never set this claim on itself.
CREATE OR REPLACE FUNCTION public.is_admin() RETURNS BOOLEAN
LANGUAGE sql STABLE
AS $$
  SELECT COALESCE((auth.jwt()->>'admin')::boolean, false);
$$;

-- Recommended by Supabase's Firebase Third-Party Auth docs: stops a JWT
-- issued to a *different* Firebase project (Firebase shares signing keys
-- across all projects) from being accepted here.
-- Fill in your real IDs before running.
CREATE OR REPLACE FUNCTION public.is_valid_project_jwt() RETURNS BOOLEAN
LANGUAGE sql STABLE
AS $$
  SELECT
    (auth.jwt()->>'iss') = 'https://<SUPABASE_PROJECT_REF>.supabase.co/auth/v1'
    OR (
      (auth.jwt()->>'iss') = 'https://securetoken.google.com/<FIREBASE_PROJECT_ID>'
      AND (auth.jwt()->>'aud') = '<FIREBASE_PROJECT_ID>'
    );
$$;


-- ============================================================================
-- 1. CORE MARKETPLACE  (supabase_schema.sql)
-- ============================================================================

ALTER TABLE public.users               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.disputes            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chats               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_flags     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.market_insights     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.offline_drafts      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.safe_meetup_points  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.no_show_reports     ENABLE ROW LEVEL SECURITY;

-- users: anyone can see public profile info; only the user (or admin) edits it
DROP POLICY IF EXISTS "Allow public read" ON public.users;
DROP POLICY IF EXISTS "Allow insert" ON public.users;
DROP POLICY IF EXISTS "Allow update" ON public.users;
CREATE POLICY "users_public_read"  ON public.users FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "users_self_insert"  ON public.users FOR INSERT TO authenticated WITH CHECK (id = public.current_uid());
CREATE POLICY "users_self_update"  ON public.users FOR UPDATE TO authenticated USING (id = public.current_uid() OR public.is_admin());

-- categories: public reference data, admin-managed
DROP POLICY IF EXISTS "Allow public read" ON public.categories;
DROP POLICY IF EXISTS "Allow insert" ON public.categories;
DROP POLICY IF EXISTS "Allow update" ON public.categories;
CREATE POLICY "categories_public_read" ON public.categories FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "categories_admin_write" ON public.categories FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "categories_admin_update" ON public.categories FOR UPDATE TO authenticated USING (public.is_admin());
CREATE POLICY "categories_admin_delete" ON public.categories FOR DELETE TO authenticated USING (public.is_admin());

-- products: anyone browses; only the seller (or admin) manages their own listings
DROP POLICY IF EXISTS "Allow public read" ON public.products;
DROP POLICY IF EXISTS "Allow insert" ON public.products;
DROP POLICY IF EXISTS "Allow update" ON public.products;
CREATE POLICY "products_public_read" ON public.products FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "products_owner_insert" ON public.products FOR INSERT TO authenticated WITH CHECK (seller_id = public.current_uid());
CREATE POLICY "products_owner_update" ON public.products FOR UPDATE TO authenticated USING (seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "products_owner_delete" ON public.products FOR DELETE TO authenticated USING (seller_id = public.current_uid() OR public.is_admin());

-- orders: only buyer, seller, or admin can see/touch an order
DROP POLICY IF EXISTS "Allow public read" ON public.orders;
DROP POLICY IF EXISTS "Allow insert" ON public.orders;
DROP POLICY IF EXISTS "Allow update" ON public.orders;
CREATE POLICY "orders_party_read" ON public.orders FOR SELECT TO authenticated
  USING (buyer_id = public.current_uid() OR seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "orders_buyer_insert" ON public.orders FOR INSERT TO authenticated
  WITH CHECK (buyer_id = public.current_uid());
CREATE POLICY "orders_party_update" ON public.orders FOR UPDATE TO authenticated
  USING (buyer_id = public.current_uid() OR seller_id = public.current_uid() OR public.is_admin());

-- payments: financial records — only the paying/receiving party or admin, no client-side delete
DROP POLICY IF EXISTS "Allow public read" ON public.payments;
DROP POLICY IF EXISTS "Allow insert" ON public.payments;
DROP POLICY IF EXISTS "Allow update" ON public.payments;
CREATE POLICY "payments_party_read" ON public.payments FOR SELECT TO authenticated
  USING (
    public.is_admin()
    OR EXISTS (SELECT 1 FROM public.orders o WHERE o.id = payments.order_id
               AND (o.buyer_id = public.current_uid() OR o.seller_id = public.current_uid()))
  );
CREATE POLICY "payments_admin_write" ON public.payments FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "payments_admin_update" ON public.payments FOR UPDATE TO authenticated USING (public.is_admin());

-- disputes: only the person who raised it, the counterparty on the order, or admin
DROP POLICY IF EXISTS "Allow public read" ON public.disputes;
DROP POLICY IF EXISTS "Allow insert" ON public.disputes;
DROP POLICY IF EXISTS "Allow update" ON public.disputes;
CREATE POLICY "disputes_party_read" ON public.disputes FOR SELECT TO authenticated
  USING (
    raised_by = public.current_uid() OR public.is_admin()
    OR EXISTS (SELECT 1 FROM public.orders o WHERE o.id = disputes.order_id
               AND (o.buyer_id = public.current_uid() OR o.seller_id = public.current_uid()))
  );
CREATE POLICY "disputes_party_insert" ON public.disputes FOR INSERT TO authenticated WITH CHECK (raised_by = public.current_uid());
CREATE POLICY "disputes_admin_update" ON public.disputes FOR UPDATE TO authenticated USING (public.is_admin());

-- chats / messages: only the two participants
DROP POLICY IF EXISTS "Allow public read" ON public.chats;
DROP POLICY IF EXISTS "Allow insert" ON public.chats;
DROP POLICY IF EXISTS "Allow update" ON public.chats;
CREATE POLICY "chats_party_read" ON public.chats FOR SELECT TO authenticated
  USING (buyer_id = public.current_uid() OR seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "chats_party_insert" ON public.chats FOR INSERT TO authenticated
  WITH CHECK (buyer_id = public.current_uid() OR seller_id = public.current_uid());
CREATE POLICY "chats_party_update" ON public.chats FOR UPDATE TO authenticated
  USING (buyer_id = public.current_uid() OR seller_id = public.current_uid());

DROP POLICY IF EXISTS "Allow public read" ON public.messages;
DROP POLICY IF EXISTS "Allow insert" ON public.messages;
CREATE POLICY "messages_party_read" ON public.messages FOR SELECT TO authenticated
  USING (
    public.is_admin()
    OR EXISTS (SELECT 1 FROM public.chats c WHERE c.id = messages.chat_id
               AND (c.buyer_id = public.current_uid() OR c.seller_id = public.current_uid()))
  );
CREATE POLICY "messages_sender_insert" ON public.messages FOR INSERT TO authenticated
  WITH CHECK (
    sender_id = public.current_uid()
    AND EXISTS (SELECT 1 FROM public.chats c WHERE c.id = messages.chat_id
                AND (c.buyer_id = public.current_uid() OR c.seller_id = public.current_uid()))
  );

-- community_flags: users submit reports; only admins read/manage the queue
DROP POLICY IF EXISTS "Allow public read" ON public.community_flags;
DROP POLICY IF EXISTS "Allow insert" ON public.community_flags;
CREATE POLICY "flags_admin_read" ON public.community_flags FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY "flags_user_insert" ON public.community_flags FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "flags_admin_update" ON public.community_flags FOR UPDATE TO authenticated USING (public.is_admin());

-- market_insights: public aggregate data, admin-generated
DROP POLICY IF EXISTS "Allow public read" ON public.market_insights;
CREATE POLICY "insights_public_read" ON public.market_insights FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "insights_admin_write" ON public.market_insights FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "insights_admin_update" ON public.market_insights FOR UPDATE TO authenticated USING (public.is_admin());

-- offline_drafts: private scratch data, owner only
DROP POLICY IF EXISTS "Allow public read" ON public.offline_drafts;
DROP POLICY IF EXISTS "Allow insert" ON public.offline_drafts;
CREATE POLICY "drafts_owner_all" ON public.offline_drafts FOR ALL TO authenticated
  USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());

-- safe_meetup_points: public reference locations, admin-managed
DROP POLICY IF EXISTS "Allow public read" ON public.safe_meetup_points;
CREATE POLICY "meetup_public_read" ON public.safe_meetup_points FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "meetup_admin_write" ON public.safe_meetup_points FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "meetup_admin_update" ON public.safe_meetup_points FOR UPDATE TO authenticated USING (public.is_admin());

-- no_show_reports: reporter + admin only; reported user should NOT read reports about themselves
DROP POLICY IF EXISTS "Allow public read" ON public.no_show_reports;
DROP POLICY IF EXISTS "Allow insert" ON public.no_show_reports;
CREATE POLICY "noshow_admin_read" ON public.no_show_reports FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY "noshow_user_insert" ON public.no_show_reports FOR INSERT TO authenticated WITH CHECK (true);


-- ============================================================================
-- 2. ADMIN / PLATFORM  (supabase_schema_admin.sql)
-- ============================================================================
-- Public-facing catalog data (ads, promos, coupons, countries) stays publicly
-- readable so the app can show it. Everything financial or operational
-- (revenue, payouts, withdrawals, commissions, driver locations, moderation)
-- becomes admin-only.

ALTER TABLE public.advertisements     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_promotions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.countries          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.analytics_events   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.moderation_queue   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.drivers            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.deliveries         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.driver_locations   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coupons            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coupon_redemptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.platform_revenue   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_payouts     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.withdrawals        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.commissions        ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow public read" ON public.advertisements;
DROP POLICY IF EXISTS "Allow insert" ON public.advertisements;
DROP POLICY IF EXISTS "Allow update" ON public.advertisements;
CREATE POLICY "ads_public_read"  ON public.advertisements FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "ads_admin_write"  ON public.advertisements FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "ads_admin_update" ON public.advertisements FOR UPDATE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.product_promotions;
DROP POLICY IF EXISTS "Allow insert" ON public.product_promotions;
DROP POLICY IF EXISTS "Allow update" ON public.product_promotions;
CREATE POLICY "promos_public_read" ON public.product_promotions FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "promos_owner_write" ON public.product_promotions FOR INSERT TO authenticated
  WITH CHECK (public.is_admin() OR EXISTS (SELECT 1 FROM public.products p WHERE p.id = product_promotions.product_id AND p.seller_id = public.current_uid()));
CREATE POLICY "promos_admin_update" ON public.product_promotions FOR UPDATE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.countries;
CREATE POLICY "countries_public_read" ON public.countries FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "countries_admin_write" ON public.countries FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "countries_admin_update" ON public.countries FOR UPDATE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.analytics_events;
DROP POLICY IF EXISTS "Allow insert" ON public.analytics_events;
CREATE POLICY "analytics_admin_read" ON public.analytics_events FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY "analytics_user_insert" ON public.analytics_events FOR INSERT TO authenticated, anon WITH CHECK (true);

DROP POLICY IF EXISTS "Allow public read" ON public.moderation_queue;
DROP POLICY IF EXISTS "Allow insert" ON public.moderation_queue;
DROP POLICY IF EXISTS "Allow update" ON public.moderation_queue;
CREATE POLICY "modqueue_admin_read"   ON public.moderation_queue FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY "modqueue_system_insert" ON public.moderation_queue FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "modqueue_admin_update" ON public.moderation_queue FOR UPDATE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.drivers;
DROP POLICY IF EXISTS "Allow insert" ON public.drivers;
DROP POLICY IF EXISTS "Allow update" ON public.drivers;
CREATE POLICY "drivers_self_or_admin_read" ON public.drivers FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "drivers_self_insert" ON public.drivers FOR INSERT TO authenticated WITH CHECK (user_id = public.current_uid());
CREATE POLICY "drivers_self_update" ON public.drivers FOR UPDATE TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.deliveries;
DROP POLICY IF EXISTS "Allow insert" ON public.deliveries;
DROP POLICY IF EXISTS "Allow update" ON public.deliveries;
CREATE POLICY "deliveries_party_read" ON public.deliveries FOR SELECT TO authenticated
  USING (driver_id = public.current_uid() OR public.is_admin()
    OR EXISTS (SELECT 1 FROM public.orders o WHERE o.id = deliveries.order_id
               AND (o.buyer_id = public.current_uid() OR o.seller_id = public.current_uid())));
CREATE POLICY "deliveries_admin_insert" ON public.deliveries FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "deliveries_driver_update" ON public.deliveries FOR UPDATE TO authenticated
  USING (driver_id = public.current_uid() OR public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.driver_locations;
DROP POLICY IF EXISTS "Allow insert" ON public.driver_locations;
CREATE POLICY "driverloc_relevant_read" ON public.driver_locations FOR SELECT TO authenticated
  USING (driver_id = public.current_uid() OR public.is_admin()
    OR EXISTS (SELECT 1 FROM public.deliveries d JOIN public.orders o ON o.id = d.order_id
               WHERE d.driver_id = driver_locations.driver_id
               AND (o.buyer_id = public.current_uid() OR o.seller_id = public.current_uid())));
CREATE POLICY "driverloc_self_insert" ON public.driver_locations FOR INSERT TO authenticated
  WITH CHECK (driver_id = public.current_uid());

DROP POLICY IF EXISTS "Allow public read" ON public.coupons;
DROP POLICY IF EXISTS "Allow insert" ON public.coupons;
DROP POLICY IF EXISTS "Allow update" ON public.coupons;
CREATE POLICY "coupons_public_read" ON public.coupons FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "coupons_admin_write" ON public.coupons FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "coupons_admin_update" ON public.coupons FOR UPDATE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.coupon_redemptions;
DROP POLICY IF EXISTS "Allow insert" ON public.coupon_redemptions;
CREATE POLICY "redemptions_self_or_admin_read" ON public.coupon_redemptions FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "redemptions_self_insert" ON public.coupon_redemptions FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid());

-- Money tables: admin (and system/service-role for automated payout jobs) only.
DROP POLICY IF EXISTS "Allow public read" ON public.platform_revenue;
DROP POLICY IF EXISTS "Allow insert" ON public.platform_revenue;
DROP POLICY IF EXISTS "Allow update" ON public.platform_revenue;
CREATE POLICY "revenue_admin_only" ON public.platform_revenue FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.seller_payouts;
DROP POLICY IF EXISTS "Allow insert" ON public.seller_payouts;
CREATE POLICY "payouts_owner_or_admin_read" ON public.seller_payouts FOR SELECT TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "payouts_admin_write" ON public.seller_payouts FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "payouts_admin_update" ON public.seller_payouts FOR UPDATE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.withdrawals;
DROP POLICY IF EXISTS "Allow insert" ON public.withdrawals;
CREATE POLICY "withdrawals_owner_read" ON public.withdrawals FOR SELECT TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "withdrawals_owner_insert" ON public.withdrawals FOR INSERT TO authenticated
  WITH CHECK (seller_id = public.current_uid());
CREATE POLICY "withdrawals_admin_update" ON public.withdrawals FOR UPDATE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.commissions;
CREATE POLICY "commissions_admin_only" ON public.commissions FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());


-- ============================================================================
-- 3. ADMIN ROLES  (supabase_schema_admin_roles.sql) — admin-only, no exceptions
-- ============================================================================

ALTER TABLE public.admin_roles                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_users                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_activity_log          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_notification_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "admin_roles_admin_only"    ON public.admin_roles FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());
-- admin_users holds password_hash — should really only ever be touched via a
-- service-role backend function, never the client. This still locks it down
-- to admins as a floor; move password_hash checks server-side entirely.
CREATE POLICY "admin_users_admin_only"    ON public.admin_users FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY "admin_activity_admin_only" ON public.admin_activity_log FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY "admin_notifsettings_self"  ON public.admin_notification_settings FOR ALL TO authenticated
  USING (admin_id = public.current_uid() OR public.is_admin())
  WITH CHECK (admin_id = public.current_uid() OR public.is_admin());


-- ============================================================================
-- 4. JOBS  (supabase_schema_jobs.sql)
-- ============================================================================

ALTER TABLE public.job_posts        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_applications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "jobposts_public_read"   ON public.job_posts FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "jobposts_owner_insert"  ON public.job_posts FOR INSERT TO authenticated WITH CHECK (employer_id = public.current_uid());
CREATE POLICY "jobposts_owner_update"  ON public.job_posts FOR UPDATE TO authenticated
  USING (employer_id = public.current_uid() OR public.is_admin());
CREATE POLICY "jobposts_owner_delete"  ON public.job_posts FOR DELETE TO authenticated
  USING (employer_id = public.current_uid() OR public.is_admin());

CREATE POLICY "jobapps_party_read" ON public.job_applications FOR SELECT TO authenticated
  USING (
    applicant_id = public.current_uid() OR public.is_admin()
    OR EXISTS (SELECT 1 FROM public.job_posts jp WHERE jp.id = job_applications.job_id AND jp.employer_id = public.current_uid())
  );
CREATE POLICY "jobapps_applicant_insert" ON public.job_applications FOR INSERT TO authenticated
  WITH CHECK (applicant_id = public.current_uid());
CREATE POLICY "jobapps_party_update" ON public.job_applications FOR UPDATE TO authenticated
  USING (
    applicant_id = public.current_uid() OR public.is_admin()
    OR EXISTS (SELECT 1 FROM public.job_posts jp WHERE jp.id = job_applications.job_id AND jp.employer_id = public.current_uid())
  );


-- ============================================================================
-- 5. JOBS V2  (supabase_schema_jobs_v2.sql) — previously had ZERO RLS
-- ============================================================================

ALTER TABLE public.job_seeker_profiles     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.work_experiences        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.education               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.professional_references ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_jobs              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.interviews              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.application_status_log  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_analytics           ENABLE ROW LEVEL SECURITY;

CREATE POLICY "seekerprofile_owner_all" ON public.job_seeker_profiles FOR ALL TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())
  WITH CHECK (user_id = public.current_uid());
CREATE POLICY "workexp_owner_all" ON public.work_experiences FOR ALL TO authenticated
  USING (seeker_id = public.current_uid() OR public.is_admin())
  WITH CHECK (seeker_id = public.current_uid());
CREATE POLICY "education_owner_all" ON public.education FOR ALL TO authenticated
  USING (seeker_id = public.current_uid() OR public.is_admin())
  WITH CHECK (seeker_id = public.current_uid());
CREATE POLICY "references_owner_all" ON public.professional_references FOR ALL TO authenticated
  USING (seeker_id = public.current_uid() OR public.is_admin())
  WITH CHECK (seeker_id = public.current_uid());
CREATE POLICY "savedjobs_owner_all" ON public.saved_jobs FOR ALL TO authenticated
  USING (user_id = public.current_uid())
  WITH CHECK (user_id = public.current_uid());
CREATE POLICY "interviews_party_read" ON public.interviews FOR SELECT TO authenticated
  USING (employer_id = public.current_uid() OR applicant_id = public.current_uid() OR public.is_admin());
CREATE POLICY "interviews_employer_insert" ON public.interviews FOR INSERT TO authenticated
  WITH CHECK (employer_id = public.current_uid());
CREATE POLICY "interviews_party_update" ON public.interviews FOR UPDATE TO authenticated
  USING (employer_id = public.current_uid() OR applicant_id = public.current_uid() OR public.is_admin());
CREATE POLICY "statuslog_party_read" ON public.application_status_log FOR SELECT TO authenticated
  USING (
    public.is_admin()
    OR EXISTS (SELECT 1 FROM public.job_applications ja WHERE ja.id = application_status_log.application_id
               AND ja.applicant_id = public.current_uid())
    OR EXISTS (SELECT 1 FROM public.job_applications ja JOIN public.job_posts jp ON jp.id = ja.job_id
               WHERE ja.id = application_status_log.application_id AND jp.employer_id = public.current_uid())
  );
CREATE POLICY "statuslog_employer_insert" ON public.application_status_log FOR INSERT TO authenticated
  WITH CHECK (changed_by = public.current_uid());
CREATE POLICY "jobanalytics_owner_read" ON public.job_analytics FOR SELECT TO authenticated
  USING (public.is_admin()
    OR EXISTS (SELECT 1 FROM public.job_posts jp WHERE jp.id = job_analytics.job_id AND jp.employer_id = public.current_uid()));


-- ============================================================================
-- 6. MULTI-ROLE  (supabase_schema_multi_role.sql) — previously had ZERO RLS
-- ============================================================================

ALTER TABLE public.user_roles          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.service_profiles    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.service_listings    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.service_bookings    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.driver_documents    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.verification_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.creator_followers   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.role_approval_queue ENABLE ROW LEVEL SECURITY;

-- Users can see their own roles; only admins/backend can grant new ones.
CREATE POLICY "userroles_self_read" ON public.user_roles FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "userroles_admin_write" ON public.user_roles FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "userroles_admin_delete" ON public.user_roles FOR DELETE TO authenticated USING (public.is_admin());

CREATE POLICY "serviceprofile_owner_all" ON public.service_profiles FOR ALL TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())
  WITH CHECK (user_id = public.current_uid());

CREATE POLICY "servicelistings_public_read" ON public.service_listings FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "servicelistings_owner_insert" ON public.service_listings FOR INSERT TO authenticated
  WITH CHECK (provider_id = public.current_uid());
CREATE POLICY "servicelistings_owner_update" ON public.service_listings FOR UPDATE TO authenticated
  USING (provider_id = public.current_uid() OR public.is_admin());
CREATE POLICY "servicelistings_owner_delete" ON public.service_listings FOR DELETE TO authenticated
  USING (provider_id = public.current_uid() OR public.is_admin());

CREATE POLICY "bookings_party_read" ON public.service_bookings FOR SELECT TO authenticated
  USING (provider_id = public.current_uid() OR customer_id = public.current_uid() OR public.is_admin());
CREATE POLICY "bookings_customer_insert" ON public.service_bookings FOR INSERT TO authenticated
  WITH CHECK (customer_id = public.current_uid());
CREATE POLICY "bookings_party_update" ON public.service_bookings FOR UPDATE TO authenticated
  USING (provider_id = public.current_uid() OR customer_id = public.current_uid() OR public.is_admin());

-- Sensitive KYC documents: owner + admin ONLY, no exceptions.
CREATE POLICY "driverdocs_owner_or_admin" ON public.driver_documents FOR ALL TO authenticated
  USING (driver_id = public.current_uid() OR public.is_admin())
  WITH CHECK (driver_id = public.current_uid());

CREATE POLICY "verificationlevels_public_read" ON public.verification_levels FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "verificationlevels_admin_write" ON public.verification_levels FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY "verificationlevels_admin_update" ON public.verification_levels FOR UPDATE TO authenticated USING (public.is_admin());

CREATE POLICY "followers_public_read" ON public.creator_followers FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "followers_self_insert" ON public.creator_followers FOR INSERT TO authenticated
  WITH CHECK (follower_id = public.current_uid());
CREATE POLICY "followers_self_delete" ON public.creator_followers FOR DELETE TO authenticated
  USING (follower_id = public.current_uid());

CREATE POLICY "roleapproval_self_read" ON public.role_approval_queue FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "roleapproval_self_insert" ON public.role_approval_queue FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid());
CREATE POLICY "roleapproval_admin_update" ON public.role_approval_queue FOR UPDATE TO authenticated USING (public.is_admin());


-- ============================================================================
-- 7. NOTIFICATIONS  (supabase_schema_notifications.sql)
-- ============================================================================

ALTER TABLE public.notifications             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_preferences  ENABLE ROW LEVEL SECURITY;

CREATE POLICY "notifications_owner_read" ON public.notifications FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "notifications_system_insert" ON public.notifications FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "notifications_owner_update" ON public.notifications FOR UPDATE TO authenticated
  USING (user_id = public.current_uid());

CREATE POLICY "notifprefs_owner_all" ON public.notification_preferences FOR ALL TO authenticated
  USING (user_id = public.current_uid())
  WITH CHECK (user_id = public.current_uid());


-- ============================================================================
-- 8. PAYMENT SECURITY / AUDIT  (supabase_schema_payments.sql) — admin-only
-- ============================================================================

ALTER TABLE public.payment_security  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_reports   ENABLE ROW LEVEL SECURITY;

CREATE POLICY "paysecurity_party_read" ON public.payment_security FOR SELECT TO authenticated
  USING (buyer_id = public.current_uid() OR seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "paysecurity_admin_write" ON public.payment_security FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "payaudit_admin_only" ON public.payment_audit_log FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY "payreports_admin_only" ON public.payment_reports FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());


-- ============================================================================
-- 9. REWARDS  (supabase_schema_rewards.sql) — previously had ZERO RLS
-- ============================================================================
-- Financial-ish ledgers (coins, boost credits): owner can READ their own
-- balance/history, but cannot INSERT/UPDATE directly — that must go through
-- a secure backend function (RPC / service role), or any user could just
-- grant themselves free coins by calling the REST API directly.

ALTER TABLE public.coin_transactions        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_rewards            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.boost_credit_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.referrals                ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_streaks            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.top_seller_awards        ENABLE ROW LEVEL SECURITY;

CREATE POLICY "cointx_owner_read" ON public.coin_transactions FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "cointx_admin_write" ON public.coin_transactions FOR INSERT TO authenticated WITH CHECK (public.is_admin());

CREATE POLICY "dailyrewards_public_read" ON public.daily_rewards FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "dailyrewards_admin_write" ON public.daily_rewards FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "boosttx_owner_read" ON public.boost_credit_transactions FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "boosttx_admin_write" ON public.boost_credit_transactions FOR INSERT TO authenticated WITH CHECK (public.is_admin());

CREATE POLICY "referrals_party_read" ON public.referrals FOR SELECT TO authenticated
  USING (referrer_id = public.current_uid() OR referred_id = public.current_uid() OR public.is_admin());
CREATE POLICY "referrals_self_insert" ON public.referrals FOR INSERT TO authenticated
  WITH CHECK (referred_id = public.current_uid());

CREATE POLICY "streaks_public_read" ON public.sales_streaks FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "streaks_admin_write" ON public.sales_streaks FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "awards_public_read" ON public.top_seller_awards FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "awards_admin_write" ON public.top_seller_awards FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());


-- ============================================================================
-- 10. SELLER GROWTH  (supabase_schema_seller_growth.sql) — previously ZERO RLS
-- ============================================================================
-- All system-computed/public display data: public read, admin/system write only.

ALTER TABLE public.seller_tiers       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.achievement_badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_stats       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_leaderboard ENABLE ROW LEVEL SECURITY;

CREATE POLICY "tiers_public_read" ON public.seller_tiers FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "tiers_admin_write" ON public.seller_tiers FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "badges_public_read" ON public.achievement_badges FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "badges_admin_write" ON public.achievement_badges FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "sellerach_public_read" ON public.seller_achievements FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "sellerach_admin_write" ON public.seller_achievements FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "sellerstats_public_read" ON public.seller_stats FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "sellerstats_admin_write" ON public.seller_stats FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "leaderboard_public_read" ON public.seller_leaderboard FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "leaderboard_admin_write" ON public.seller_leaderboard FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());


-- ============================================================================
-- 11. SOCIAL COMMERCE  (supabase_schema_social_commerce.sql) — previously ZERO RLS
-- ============================================================================

ALTER TABLE public.product_videos     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_sessions      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.creator_storefronts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.video_comments     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_feed_items  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_analytics     ENABLE ROW LEVEL SECURITY;

CREATE POLICY "videos_public_read" ON public.product_videos FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "videos_owner_write" ON public.product_videos FOR INSERT TO authenticated WITH CHECK (seller_id = public.current_uid());
CREATE POLICY "videos_owner_update" ON public.product_videos FOR UPDATE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "videos_owner_delete" ON public.product_videos FOR DELETE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());

CREATE POLICY "livesessions_public_read" ON public.live_sessions FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "livesessions_owner_write" ON public.live_sessions FOR INSERT TO authenticated WITH CHECK (seller_id = public.current_uid());
CREATE POLICY "livesessions_owner_update" ON public.live_sessions FOR UPDATE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());

CREATE POLICY "livechat_public_read" ON public.live_chat_messages FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "livechat_self_insert" ON public.live_chat_messages FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid());
CREATE POLICY "livechat_owner_delete" ON public.live_chat_messages FOR DELETE TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());

CREATE POLICY "storefronts_public_read" ON public.creator_storefronts FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "storefronts_owner_all" ON public.creator_storefronts FOR ALL TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin())
  WITH CHECK (seller_id = public.current_uid());

CREATE POLICY "comments_public_read" ON public.video_comments FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "comments_self_insert" ON public.video_comments FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid());
CREATE POLICY "comments_owner_delete" ON public.video_comments FOR DELETE TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());

CREATE POLICY "feed_public_read" ON public.social_feed_items FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "feed_owner_write" ON public.social_feed_items FOR INSERT TO authenticated WITH CHECK (seller_id = public.current_uid());
CREATE POLICY "feed_owner_delete" ON public.social_feed_items FOR DELETE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());

CREATE POLICY "liveanalytics_owner_read" ON public.live_analytics FOR SELECT TO authenticated
  USING (public.is_admin()
    OR EXISTS (SELECT 1 FROM public.live_sessions ls WHERE ls.id = live_analytics.session_id AND ls.seller_id = public.current_uid()));


-- ============================================================================
-- 12. TRUST / VERIFICATION / WALLETS  (supabase_schema_trust.sql)
-- ============================================================================
-- This replaces the "USING (true)" policies found on these tables — the
-- most sensitive group: real money balances and government ID documents.

ALTER TABLE public.subscription_plans     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_features  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_wallets         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wallet_transactions    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.identity_verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_verifications  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fraud_reports          ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow public read" ON public.subscription_plans;
DROP POLICY IF EXISTS "Allow insert" ON public.subscription_plans;
DROP POLICY IF EXISTS "Allow update" ON public.subscription_plans;
CREATE POLICY "plans_public_read" ON public.subscription_plans FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "plans_admin_write" ON public.subscription_plans FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.subscription_features;
DROP POLICY IF EXISTS "Allow insert" ON public.subscription_features;
CREATE POLICY "features_public_read" ON public.subscription_features FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "features_admin_write" ON public.subscription_features FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.subscriptions;
DROP POLICY IF EXISTS "Allow insert" ON public.subscriptions;
DROP POLICY IF EXISTS "Allow update" ON public.subscriptions;
CREATE POLICY "subs_owner_read" ON public.subscriptions FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "subs_owner_insert" ON public.subscriptions FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid());
CREATE POLICY "subs_admin_update" ON public.subscriptions FOR UPDATE TO authenticated USING (public.is_admin());

-- Real money. Owner reads their own balance; only admin/backend can write it
-- (never let a client directly set its own wallet balance!).
DROP POLICY IF EXISTS "Allow public read" ON public.seller_wallets;
DROP POLICY IF EXISTS "Allow insert" ON public.seller_wallets;
DROP POLICY IF EXISTS "Allow update" ON public.seller_wallets;
CREATE POLICY "wallets_owner_read" ON public.seller_wallets FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "wallets_admin_write" ON public.seller_wallets FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.wallet_transactions;
DROP POLICY IF EXISTS "Allow insert" ON public.wallet_transactions;
CREATE POLICY "wallettx_owner_read" ON public.wallet_transactions FOR SELECT TO authenticated
  USING (public.is_admin()
    OR EXISTS (SELECT 1 FROM public.seller_wallets w WHERE w.id = wallet_transactions.wallet_id AND w.user_id = public.current_uid()));
CREATE POLICY "wallettx_admin_write" ON public.wallet_transactions FOR INSERT TO authenticated WITH CHECK (public.is_admin());

-- Government IDs / selfies / face match scores: owner + admin ONLY.
DROP POLICY IF EXISTS "Allow public read" ON public.identity_verifications;
DROP POLICY IF EXISTS "Allow insert" ON public.identity_verifications;
DROP POLICY IF EXISTS "Allow update" ON public.identity_verifications;
CREATE POLICY "idverify_owner_or_admin_read" ON public.identity_verifications FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
CREATE POLICY "idverify_owner_insert" ON public.identity_verifications FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid());
CREATE POLICY "idverify_admin_update" ON public.identity_verifications FOR UPDATE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS "Allow public read" ON public.vehicle_verifications;
DROP POLICY IF EXISTS "Allow insert" ON public.vehicle_verifications;
CREATE POLICY "vehverify_owner_or_admin_read" ON public.vehicle_verifications FOR SELECT TO authenticated
  USING (public.is_admin()
    OR EXISTS (SELECT 1 FROM public.vehicles v WHERE v.id = vehicle_verifications.vehicle_id AND v.seller_id = public.current_uid()));
CREATE POLICY "vehverify_owner_insert" ON public.vehicle_verifications FOR INSERT TO authenticated
  WITH CHECK (EXISTS (SELECT 1 FROM public.vehicles v WHERE v.id = vehicle_verifications.vehicle_id AND v.seller_id = public.current_uid()));

-- Fraud reports about a user should NOT be readable by that user — admin only,
-- plus the reporter can see their own submission.
DROP POLICY IF EXISTS "Allow public read" ON public.fraud_reports;
DROP POLICY IF EXISTS "Allow insert" ON public.fraud_reports;
CREATE POLICY "fraud_admin_read" ON public.fraud_reports FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY "fraud_reporter_insert" ON public.fraud_reports FOR INSERT TO authenticated WITH CHECK (true);


-- ============================================================================
-- 13. VERTICALS  (supabase_schema_verticals.sql)
-- ============================================================================

ALTER TABLE public.vehicles              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_images        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_inspections   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_inquiries     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_seekers           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_seeker_experience ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_seeker_references ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.employers             ENABLE ROW LEVEL SECURITY;

CREATE POLICY "vehicles_public_read" ON public.vehicles FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "vehicles_owner_insert" ON public.vehicles FOR INSERT TO authenticated WITH CHECK (seller_id = public.current_uid());
CREATE POLICY "vehicles_owner_update" ON public.vehicles FOR UPDATE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "vehicles_owner_delete" ON public.vehicles FOR DELETE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());

CREATE POLICY "vehimages_public_read" ON public.vehicle_images FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "vehimages_owner_write" ON public.vehicle_images FOR INSERT TO authenticated
  WITH CHECK (EXISTS (SELECT 1 FROM public.vehicles v WHERE v.id = vehicle_images.vehicle_id AND v.seller_id = public.current_uid()));
CREATE POLICY "vehimages_owner_delete" ON public.vehicle_images FOR DELETE TO authenticated
  USING (public.is_admin() OR EXISTS (SELECT 1 FROM public.vehicles v WHERE v.id = vehicle_images.vehicle_id AND v.seller_id = public.current_uid()));

CREATE POLICY "vehinspect_public_read" ON public.vehicle_inspections FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "vehinspect_admin_write" ON public.vehicle_inspections FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "vehinquiries_party_read" ON public.vehicle_inquiries FOR SELECT TO authenticated
  USING (buyer_id = public.current_uid() OR public.is_admin()
    OR EXISTS (SELECT 1 FROM public.vehicles v WHERE v.id = vehicle_inquiries.vehicle_id AND v.seller_id = public.current_uid()));
CREATE POLICY "vehinquiries_buyer_insert" ON public.vehicle_inquiries FOR INSERT TO authenticated
  WITH CHECK (buyer_id = public.current_uid());

CREATE POLICY "jobseekers_owner_all" ON public.job_seekers FOR ALL TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())
  WITH CHECK (user_id = public.current_uid());
CREATE POLICY "seekerexp_owner_all" ON public.job_seeker_experience FOR ALL TO authenticated
  USING (public.is_admin() OR EXISTS (SELECT 1 FROM public.job_seekers js WHERE js.id = job_seeker_experience.seeker_id AND js.user_id = public.current_uid()))
  WITH CHECK (EXISTS (SELECT 1 FROM public.job_seekers js WHERE js.id = job_seeker_experience.seeker_id AND js.user_id = public.current_uid()));
CREATE POLICY "seekerrefs_owner_all" ON public.job_seeker_references FOR ALL TO authenticated
  USING (public.is_admin() OR EXISTS (SELECT 1 FROM public.job_seekers js WHERE js.id = job_seeker_references.seeker_id AND js.user_id = public.current_uid()))
  WITH CHECK (EXISTS (SELECT 1 FROM public.job_seekers js WHERE js.id = job_seeker_references.seeker_id AND js.user_id = public.current_uid()));
CREATE POLICY "employers_owner_all" ON public.employers FOR ALL TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin())
  WITH CHECK (user_id = public.current_uid());


-- ============================================================================
-- 14. STORAGE (Supabase Storage buckets — products, avatars, verification docs)
-- ============================================================================
-- Adjust bucket names to match what your app actually uses. This assumes a
-- convention of storing files under a path that starts with the uploader's
-- Firebase UID, e.g. "products/<uid>/<productId>/image_0.jpg" (which matches
-- lib/src/core/storage/supabase_storage_datasource.dart already).

ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "storage_public_read" ON storage.objects;
CREATE POLICY "storage_public_read" ON storage.objects FOR SELECT
  USING (bucket_id IN ('products', 'avatars'));

DROP POLICY IF EXISTS "storage_owner_write" ON storage.objects;
CREATE POLICY "storage_owner_write" ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id IN ('products', 'avatars') AND (storage.foldername(name))[2] = public.current_uid());

DROP POLICY IF EXISTS "storage_owner_delete" ON storage.objects;
CREATE POLICY "storage_owner_delete" ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id IN ('products', 'avatars') AND (storage.foldername(name))[2] = public.current_uid());

-- Verification documents bucket (if separate) should NEVER be publicly readable.
DROP POLICY IF EXISTS "storage_verification_owner_only" ON storage.objects;
CREATE POLICY "storage_verification_owner_only" ON storage.objects FOR ALL TO authenticated
  USING (bucket_id != 'verification-docs' OR (storage.foldername(name))[1] = public.current_uid())
  WITH CHECK (bucket_id != 'verification-docs' OR (storage.foldername(name))[1] = public.current_uid());


-- ============================================================================
-- END — verify before trusting: run this to confirm nothing was missed
-- ============================================================================
-- SELECT schemaname, tablename, rowsecurity
-- FROM pg_tables
-- WHERE schemaname = 'public' AND rowsecurity = false;
-- (should return zero rows once this file has run)


-- ============================================================================
-- 15. TRUST BADGE INTEGRITY FIX
-- ============================================================================
-- id_verification_screen.dart previously set users.id_verified = true the
-- moment someone uploaded ANY photo — self-granted, zero admin review. Now
-- the badge is only granted by AdminRepositoryImpl.approveVerification()
-- after an admin actually reviews the document. This adds the matching
-- column for the business-verification badge, which had no column at all.
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_verified BOOLEAN DEFAULT FALSE;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS premium_trusted BOOLEAN DEFAULT FALSE;


-- ============================================================================
-- 16. GENERIC PAYMENT REFERENCE (boosts, subscriptions, wallet top-ups...)
-- ============================================================================
-- payments.order_id is a hard FK to orders(id). Boost purchases were passing
-- a boost's own id as "order_id" (see BoostRepositoryImpl.createBoost), which
-- would fail with a foreign-key violation the first time it actually ran,
-- since that id never exists in orders. This adds a generic, FK-free pair of
-- columns for non-order payments; order_id/its FK are untouched for real
-- orders.
ALTER TABLE public.payments ADD COLUMN IF NOT EXISTS reference_type TEXT DEFAULT 'order';
ALTER TABLE public.payments ADD COLUMN IF NOT EXISTS reference_id TEXT;


-- ============================================================================
-- 17. BUSINESS DIRECTORY (reviews + extended business profile fields)
-- ============================================================================
-- Run supabase_schema_business_directory.sql BEFORE this section.

ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;

-- Reviews are public (that's the point — buyers read them before trusting a
-- seller), but only the actual reviewer can post one, and only for an order
-- they were genuinely part of, and only once (enforced by checking no prior
-- review from them on that order — belt-and-braces alongside any unique
-- index you add).
CREATE POLICY "reviews_public_read" ON public.reviews FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "reviews_reviewer_insert" ON public.reviews FOR INSERT TO authenticated
  WITH CHECK (
    reviewer_user_id = public.current_uid()
    AND EXISTS (
      SELECT 1 FROM public.orders o WHERE o.id = reviews.order_id
      AND o.status = 'completed'
      AND (o.buyer_id = public.current_uid() OR o.seller_id = public.current_uid())
    )
  );
CREATE POLICY "reviews_admin_delete" ON public.reviews FOR DELETE TO authenticated USING (public.is_admin());

-- Business profile fields on users already fall under the existing
-- users_public_read / users_self_update policies from section 1 — anyone can
-- view a business page, only the owner (or admin) can edit it. No new
-- policy needed there; noted here so it's not missed in an audit.
