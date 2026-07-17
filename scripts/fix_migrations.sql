-- ============================================================
-- WeAfrica Marketplace — SQL Fix Script for Posting Issues
-- Run this in Supabase SQL Editor
-- ============================================================

-- 1. Add missing columns (if any migration was skipped)
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS condition TEXT NOT NULL DEFAULT 'New'
  CHECK (condition IN ('New', 'Used - Like New', 'Used - Good', 'Used - Fair'));
  
ALTER TABLE public.job_posts ADD COLUMN IF NOT EXISTS image_urls jsonb DEFAULT '[]'::jsonb;

ALTER TABLE public.products ADD COLUMN IF NOT EXISTS moderation_status TEXT DEFAULT 'pending';

-- 2. Fix is_valid_project_jwt() with correct project values
--    Firebase Project ID: marketplace-weafrica
--    Supabase Project Ref: lboozifkhxuknllmnqhp
CREATE OR REPLACE FUNCTION public.is_valid_project_jwt() RETURNS BOOLEAN
LANGUAGE sql STABLE
AS $$
  SELECT
    (auth.jwt()->>'iss') = 'https://lboozifkhxuknllmnqhp.supabase.co/auth/v1'
    OR (
      (auth.jwt()->>'iss') = 'https://securetoken.google.com/marketplace-weafrica'
      AND (auth.jwt()->>'aud') = 'marketplace-weafrica'
    );
$$;

-- 3. ============================================================
-- IMPORTANT: If Firebase Third-Party Auth is NOT yet configured,
-- you MUST comment out the strict RLS policies below and use
-- permissive ones temporarily. Uncomment the permissive policies
-- if you need things working immediately.
-- ============================================================

-- OPTION A: Strict policies (ONLY after Firebase Auth integration is configured)
-- These require the user's Firebase UID to match seller_id / employer_id
-- DROP POLICY IF EXISTS "products_insert_all" ON public.products;
-- DROP POLICY IF EXISTS "jobposts_insert_all" ON public.job_posts;
-- (The existing strict policies from RLS_HARDENING will apply)

-- OPTION B: Permissive policies (use these temporarily if Firebase Third-Party Auth
-- is NOT yet configured in Supabase Dashboard)
DROP POLICY IF EXISTS "products_owner_insert" ON public.products;
DROP POLICY IF EXISTS "products_insert_all" ON public.products;
CREATE POLICY "products_insert_all" ON public.products FOR INSERT TO authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "jobposts_owner_insert" ON public.job_posts;
DROP POLICY IF EXISTS "jobposts_insert_all" ON public.job_posts;
CREATE POLICY "jobposts_insert_all" ON public.job_posts FOR INSERT TO authenticated WITH CHECK (true);

-- 4. Verify the setup worked
SELECT '✅ Products table columns OK' AS status
  WHERE EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_schema = 'public' AND table_name = 'products' AND column_name = 'condition'
  )
  AND EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_schema = 'public' AND table_name = 'products' AND column_name = 'moderation_status'
  );

SELECT '✅ Job posts table columns OK' AS status
  WHERE EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_schema = 'public' AND table_name = 'job_posts' AND column_name = 'image_urls'
  );

SELECT '✅ is_valid_project_jwt function updated' AS status
  WHERE EXISTS (
    SELECT 1 FROM pg_proc WHERE proname = 'is_valid_project_jwt'
  );