-- Vehicle Dealer role. The `vehicles`/`vehicle_images`/`vehicle_inspections`/
-- `vehicle_inquiries` tables and their RLS already exist and are already
-- correct (hardened in 20260715000003_27table_rls_rewrite.sql) — nothing in
-- the app has ever written to them though, so this migration only adds what's
-- actually missing: a lightweight identity profile for the role (mirrors
-- employer_profiles), and a soft-delete flag on vehicles (it has none today,
-- and there is no DELETE RLS policy on the table, so "delete" must be an
-- UPDATE to a flag, not a hard delete).

CREATE TABLE IF NOT EXISTS public.vehicle_dealer_profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
    dealership_name VARCHAR(255),
    license_number VARCHAR(100),
    business_type VARCHAR(50),
    years_in_business INTEGER,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

ALTER TABLE public.vehicle_dealer_profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own vehicle dealer profile" ON public.vehicle_dealer_profiles;
CREATE POLICY "Users manage own vehicle dealer profile" ON public.vehicle_dealer_profiles
    FOR ALL USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());

ALTER TABLE public.vehicles ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;

-- VERIFY — run after applying:
-- SELECT policyname, cmd, qual, with_check FROM pg_policies WHERE tablename = 'vehicle_dealer_profiles';
-- Expect: exactly one row, "Users manage own vehicle dealer profile".
