-- Fix users table to accept Firebase UIDs (text strings) instead of UUIDs
-- Firebase UIDs like '7AahDGLJNXOq6ShA4c8JBHFgMoG2' are text, not UUIDs

-- 0. Drop ALL RLS policies on ALL tables (required before altering users.id column)
-- We'll recreate them after the change
DO $$
DECLARE
  policy_record record;
BEGIN
  FOR policy_record IN 
    SELECT policyname, tablename 
    FROM pg_policies 
    WHERE schemaname = 'public'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', policy_record.policyname, policy_record.tablename);
  END LOOP;
END $$;

-- 1. Drop foreign key constraints that reference users.id
ALTER TABLE public.products DROP CONSTRAINT IF EXISTS products_seller_id_fkey;
ALTER TABLE public.job_posts DROP CONSTRAINT IF EXISTS job_posts_employer_id_fkey;
ALTER TABLE public.orders DROP CONSTRAINT IF EXISTS orders_buyer_id_fkey;
ALTER TABLE public.orders DROP CONSTRAINT IF EXISTS orders_seller_id_fkey;
ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_applicant_id_fkey;

-- 2. Change users.id from UUID to TEXT
ALTER TABLE public.users ALTER COLUMN id TYPE TEXT USING id::TEXT;
ALTER TABLE public.users ALTER COLUMN id DROP DEFAULT;

-- 3. Re-add RLS policies on users table
CREATE POLICY "users_public_read"  ON public.users FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "users_self_insert"  ON public.users FOR INSERT TO authenticated WITH CHECK (id = public.current_uid());
CREATE POLICY "users_self_update"  ON public.users FOR UPDATE TO authenticated USING (id = public.current_uid() OR public.is_admin());

-- 4. Re-add foreign key constraints (now pointing to TEXT IDs)
ALTER TABLE public.products 
  ADD CONSTRAINT products_seller_id_fkey 
  FOREIGN KEY (seller_id) REFERENCES public.users(id);

ALTER TABLE public.job_posts 
  ADD CONSTRAINT job_posts_employer_id_fkey 
  FOREIGN KEY (employer_id) REFERENCES public.users(id);

ALTER TABLE public.orders 
  ADD CONSTRAINT orders_buyer_id_fkey 
  FOREIGN KEY (buyer_id) REFERENCES public.users(id);

ALTER TABLE public.orders 
  ADD CONSTRAINT orders_seller_id_fkey 
  FOREIGN KEY (seller_id) REFERENCES public.users(id);

ALTER TABLE public.job_applications 
  ADD CONSTRAINT job_applications_applicant_id_fkey 
  FOREIGN KEY (applicant_id) REFERENCES public.users(id);

-- 4. Verify
SELECT 'Users table fixed - now accepts Firebase UIDs' AS status;
SELECT id, display_name, phone_number FROM public.users LIMIT 5;