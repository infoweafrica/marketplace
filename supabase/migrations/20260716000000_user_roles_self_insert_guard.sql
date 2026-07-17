-- Defensive follow-up to 20260715000009_users_rls_and_privilege_lockdown.sql.
-- supabase_schema_RLS_HARDENING.sql (a repo-root draft file, never part of
-- this migrations chain) defines "userroles_admin_write" as an INSERT policy
-- restricted to admins only. If that draft was ever run by hand against this
-- project's SQL editor, it would sit alongside "Users manage own roles" as
-- an extra (harmless, since permissive policies OR together) policy — but
-- drop it anyway so user_roles has exactly one, unambiguous INSERT path.
DROP POLICY IF EXISTS "userroles_admin_write" ON public.user_roles;
DROP POLICY IF EXISTS "userroles_admin_delete" ON public.user_roles;
DROP POLICY IF EXISTS "userroles_self_read" ON public.user_roles;

DROP POLICY IF EXISTS "Users manage own roles" ON public.user_roles;
CREATE POLICY "Users manage own roles" ON public.user_roles
    FOR ALL USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());

-- VERIFY — run after applying:
-- SELECT policyname, cmd, qual, with_check FROM pg_policies WHERE tablename = 'user_roles';
-- Expect: exactly one row, "Users manage own roles".
