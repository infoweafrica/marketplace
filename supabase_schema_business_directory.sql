-- ============================================================================
-- WeAfrica Marketplace — Business Directory
-- ============================================================================
-- Adds what's needed for real business/seller profile pages: the reviews
-- table (referenced throughout the app's code but never actually defined
-- anywhere — every review query would have been failing), plus the extra
-- business-profile fields (description, contact info, photo gallery, map
-- location) that users.business_name/business_address/etc already implied
-- but had no way to actually be filled in.
-- Run this BEFORE supabase_schema_RLS_HARDENING.sql's business-directory
-- section (section 17), which locks these down.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.reviews (
  id                 TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  reviewer_user_id   TEXT REFERENCES public.users(id),
  reviewed_user_id   TEXT REFERENCES public.users(id),
  order_id           TEXT REFERENCES public.orders(id),
  rating             INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment            TEXT DEFAULT '',
  created_at         TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_reviews_reviewed ON public.reviews(reviewed_user_id);
CREATE INDEX IF NOT EXISTS idx_reviews_order ON public.reviews(order_id);

-- Extra business-profile fields on users. business_name / business_address /
-- store_banner_url / business_hours already existed but nothing ever
-- populated or displayed them — this rounds out what a real business page
-- needs: what they do, how to reach them, and where they are.
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_description TEXT DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_category TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_whatsapp TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_website TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_photos JSONB DEFAULT '[]'::JSONB;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_latitude DOUBLE PRECISION;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_longitude DOUBLE PRECISION;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS is_business BOOLEAN DEFAULT FALSE;
