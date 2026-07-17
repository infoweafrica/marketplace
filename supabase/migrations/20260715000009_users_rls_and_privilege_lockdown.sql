-- public.users has been sitting on the generic wide-open template this
-- entire time: "Allow insert" WITH CHECK(true), "Allow public read"
-- USING(true), "Allow update" USING(true) with no ownership restriction at
-- all — confirmed live via pg_policies. Any authenticated (or even public)
-- caller can currently UPDATE any other user's row, including role,
-- id_verified, is_verified, trust_score, verification_status.
--
-- Same bug, same generic-template-never-dropped pattern already found and
-- fixed on job_posts/job_applications/saved_alerts — also confirmed still
-- live on user_roles, role_approvals, seller_profiles, employer_profiles:
-- 20260711000000_create_role_system.sql added a correctly-scoped
-- "Users manage own X" policy to each of these four, but never dropped the
-- pre-existing "Allow insert/public read/update" ones already on the same
-- tables, so they still OR together and the correct policy adds nothing.
DO $$
BEGIN
  IF to_regclass('public.user_roles') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.user_roles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.user_roles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.user_roles$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.role_approvals') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.role_approvals$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.role_approvals$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.role_approvals$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.seller_profiles') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.seller_profiles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.seller_profiles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.seller_profiles$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.employer_profiles') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.employer_profiles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.employer_profiles$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.employer_profiles$sql$;
  END IF;
END $$;

-- public.users itself: public read stays (products/job posts/chat all
-- legitimately show other users' name/photo/rating — this was already
-- deliberate, not the bug), but insert/update need real ownership checks.
DROP POLICY IF EXISTS "Allow public read" ON public.users;
CREATE POLICY "users_public_read" ON public.users FOR SELECT TO authenticated, anon USING (true);

DROP POLICY IF EXISTS "Allow insert" ON public.users;
DROP POLICY IF EXISTS "users_self_insert" ON public.users;
CREATE POLICY "users_self_insert" ON public.users FOR INSERT TO authenticated
  WITH CHECK (id = public.current_uid());

DROP POLICY IF EXISTS "Allow update" ON public.users;
DROP POLICY IF EXISTS "users_self_update" ON public.users;
CREATE POLICY "users_self_update" ON public.users FOR UPDATE TO authenticated
  USING (id = public.current_uid() OR public.is_admin())
  WITH CHECK (id = public.current_uid() OR public.is_admin());

-- Row-level ownership isn't enough on its own: a user updating their *own*
-- row is legitimate for display_name/phone/business-profile fields
-- (business_repository.dart, auth_firebase_datasource.dart both do this),
-- but must never be able to grant themselves role='admin', id_verified,
-- trust_score, etc. through the exact same REST call. This trigger reverts
-- any privileged column back to its previous value unless the caller is
-- admin — an allowlist-by-default approach (anything not explicitly listed
-- as self-editable gets protected), so a new privileged column added later
-- is protected by default rather than accidentally left open.
CREATE OR REPLACE FUNCTION public.protect_privileged_user_columns()
RETURNS TRIGGER AS $$
BEGIN
  IF public.is_admin() THEN
    RETURN NEW;
  END IF;

  NEW.id := OLD.id;
  NEW.firebase_uid := OLD.firebase_uid;
  NEW.created_at := OLD.created_at;
  NEW.role := OLD.role;
  NEW.is_verified := OLD.is_verified;
  NEW.id_verified := OLD.id_verified;
  NEW.trust_score := OLD.trust_score;
  NEW.trust_score_details := OLD.trust_score_details;
  NEW.verification_status := OLD.verification_status;
  NEW.no_show_count := OLD.no_show_count;
  NEW.buyer_no_show_count := OLD.buyer_no_show_count;
  NEW.cancellation_count := OLD.cancellation_count;
  NEW.successful_pickups := OLD.successful_pickups;
  NEW.successful_sales := OLD.successful_sales;
  NEW.on_time_arrival_rate := OLD.on_time_arrival_rate;
  NEW.avg_response_time_seconds := OLD.avg_response_time_seconds;
  NEW.response_rate := OLD.response_rate;
  NEW.is_pro_seller := OLD.is_pro_seller;
  NEW.pro_seller_since := OLD.pro_seller_since;
  NEW.merchant_subscription_tier := OLD.merchant_subscription_tier;
  NEW.merchant_subscription_expires_at := OLD.merchant_subscription_expires_at;
  NEW.account_tier := OLD.account_tier;
  NEW.max_active_listings := OLD.max_active_listings;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_protect_privileged_user_columns ON public.users;
CREATE TRIGGER trg_protect_privileged_user_columns
  BEFORE UPDATE ON public.users
  FOR EACH ROW EXECUTE FUNCTION public.protect_privileged_user_columns();

-- VERIFY — run after applying:
-- SELECT tablename, policyname, cmd, qual, with_check FROM pg_policies
-- WHERE tablename IN ('users','user_roles','role_approvals','seller_profiles','employer_profiles')
-- ORDER BY tablename, policyname;
-- Expect: users has exactly 3 policies (public_read, self_insert,
-- self_update); the other 4 tables have exactly one policy each
-- ("Users manage own X" / "Users manage their own X"), no "Allow *" rows
-- left on any of them.
