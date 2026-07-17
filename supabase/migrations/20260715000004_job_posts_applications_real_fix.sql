-- job_posts and job_applications were never on the generic "Allow public
-- read/insert/update" template that 20260715000003 targets — they already
-- had their own custom-named policies from an earlier migration, so that
-- file's DROP list never touched them and they'd keep sitting there
-- alongside whatever 20260715000003 added. Since Postgres RLS policies for
-- the same command are combined with OR (permissive by default), an old
-- wide-open policy surviving next to a new restrictive one still grants
-- open access — the restrictive one adds nothing.
--
-- Two real bugs in the existing custom policies (per live pg_policies dump):
--   1. Cast bug: (auth.uid())::text = employer_id/applicant_id — same
--      Firebase-non-UUID issue as everywhere else in this project.
--   2. jobposts_insert_all / jobposts_insert_test / the pre-existing
--      job_applications_applicant_insert have no real check — anyone can
--      insert a job post or application claiming to be any employer/applicant.
--
-- This drops every one of the actual live policy names (not just the
-- generic template) before recreating, and is itself idempotent (each
-- CREATE POLICY has its own DROP POLICY IF EXISTS immediately before it) so
-- it's safe to re-run regardless of how far a previous attempt got.

DO $$
BEGIN
  IF to_regclass('public.job_posts') IS NOT NULL THEN
    -- Every known live policy name on this table, generic and custom alike.
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Anyone can view approved jobs" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_posts_owner_read" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_posts_owner_insert" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_posts_owner_update" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_posts_public_read" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "jobposts_insert_all" ON public.job_posts$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "jobposts_insert_test" ON public.job_posts$sql$;

    EXECUTE $sql$CREATE POLICY "job_posts_public_read" ON public.job_posts FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$CREATE POLICY "job_posts_owner_insert" ON public.job_posts FOR INSERT TO authenticated
  WITH CHECK (employer_id = public.current_uid())$sql$;
    EXECUTE $sql$CREATE POLICY "job_posts_owner_update" ON public.job_posts FOR UPDATE TO authenticated
  USING (employer_id = public.current_uid() OR public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.job_applications') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow public read" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow insert" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "Allow update" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_applications_parties_read" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_applications_applicant_read" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_applications_employer_read" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_applications_applicant_insert" ON public.job_applications$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "job_applications_employer_update" ON public.job_applications$sql$;

    EXECUTE $sql$CREATE POLICY "job_applications_parties_read" ON public.job_applications FOR SELECT TO authenticated
  USING (
    applicant_id = public.current_uid()
    OR public.is_admin()
    OR (SELECT employer_id FROM public.job_posts WHERE id = job_applications.job_id) = public.current_uid()
  )$sql$;
    EXECUTE $sql$CREATE POLICY "job_applications_applicant_insert" ON public.job_applications FOR INSERT TO authenticated
  WITH CHECK (applicant_id = public.current_uid())$sql$;
    EXECUTE $sql$CREATE POLICY "job_applications_employer_update" ON public.job_applications FOR UPDATE TO authenticated
  USING (
    public.is_admin()
    OR (SELECT employer_id FROM public.job_posts WHERE id = job_applications.job_id) = public.current_uid()
  )$sql$;
  END IF;
END $$;

-- VERIFY — run after applying. Expect exactly 3 policies on job_posts
-- (job_posts_public_read, job_posts_owner_insert, job_posts_owner_update)
-- and exactly 3 on job_applications (job_applications_parties_read,
-- job_applications_applicant_insert, job_applications_employer_update) —
-- nothing else, and none with qual/with_check = 'true' or null except the
-- deliberate public SELECT.
-- SELECT tablename, policyname, cmd, qual, with_check
-- FROM pg_policies
-- WHERE tablename IN ('job_posts','job_applications')
-- ORDER BY tablename, policyname;
