-- Cleanup after auditing which roles in the multi-role system (see
-- 20260711000000_create_role_system.sql) actually got built out.
--
-- driver, service_provider, and creator never grew real onboarding flows on
-- top of these stub tables — the actual driver/service-provider features
-- that did get built (become_driver_screen.dart, become_service_provider_
-- screen.dart) write to their own pre-existing tables (`drivers`,
-- `service_profiles`) instead, so driver_profiles/service_provider_profiles/
-- creator_profiles were never read or written anywhere in the app. Dropping
-- them rather than leaving dead, RLS-protected, always-empty tables around.
--
-- job_seeker_profiles is NOT touched here — unlike the other three, it's
-- genuinely in active use by JobSeekerProfileRepositoryImpl (see
-- 20260714150000_job_seeker_profiles.sql, which extended this same table).
DROP TABLE IF EXISTS public.driver_profiles;
DROP TABLE IF EXISTS public.service_provider_profiles;
DROP TABLE IF EXISTS public.creator_profiles;

-- The remaining role-system tables were written against Supabase's built-in
-- auth.uid(), which casts the JWT `sub` claim to ::uuid — this throws a hard
-- error for Firebase UIDs (not valid UUIDs), rather than just denying the
-- row. RLS_HARDENING.sql built public.current_uid() (auth.jwt()->>'sub',
-- no cast) specifically to avoid this, but this migration predates that fix
-- and was never updated. It was previously masked because
-- SupabaseDatabaseDataSource sent the anon key on every request (fixed
-- separately), so auth.uid() only ever saw an anonymous JWT with no `sub`
-- and quietly evaluated to NULL instead of erroring. Now that real user
-- tokens are sent, activateRole()/insertUserRole()/createRoleProfile() would
-- hit the cast error on every call unless these policies are updated too.
DROP POLICY IF EXISTS "Users manage own roles" ON public.user_roles;
CREATE POLICY "Users manage own roles" ON public.user_roles
    FOR ALL USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());

DROP POLICY IF EXISTS "Users manage own role approvals" ON public.role_approvals;
CREATE POLICY "Users manage own role approvals" ON public.role_approvals
    FOR ALL USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());

DROP POLICY IF EXISTS "Users manage own seller profile" ON public.seller_profiles;
CREATE POLICY "Users manage own seller profile" ON public.seller_profiles
    FOR ALL USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());

DROP POLICY IF EXISTS "Users manage own employer profile" ON public.employer_profiles;
CREATE POLICY "Users manage own employer profile" ON public.employer_profiles
    FOR ALL USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());

-- job_seeker_profiles ended up with two separate owner-management policies:
-- this migration's original "Users manage own job seeker profile" (broken,
-- dropped here — superseded by the one below) and 20260714150000_job_seeker
-- _profiles.sql's "Users manage their own job seeker profile", which is the
-- one actually matching the real, fully-columned table and is fixed here
-- instead of left duplicated.
DROP POLICY IF EXISTS "Users manage own job seeker profile" ON public.job_seeker_profiles;
DROP POLICY IF EXISTS "Users manage their own job seeker profile" ON public.job_seeker_profiles;
CREATE POLICY "Users manage their own job seeker profile" ON public.job_seeker_profiles
    FOR ALL USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());
