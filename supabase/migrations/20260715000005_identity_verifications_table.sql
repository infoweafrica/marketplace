-- identity_verifications was designed against supabase_schema_trust.sql (a
-- loose reference file, never applied) — id_verification_screen.dart,
-- business_verification_screen.dart, premium_trusted_screen.dart, and
-- admin_verifications_screen.dart all read/write this table, but it has
-- never existed in the live database. Cross-checked every column below
-- against those four call sites (not just copied from the reference file)
-- before writing this:
--   - user_id, verification_type, verification_status, created_at: all four
--   - government_id_type, government_id_front_url, selfie_photo_url: id_verification_screen.dart
--   - business_name, business_location, business_registration_number,
--     business_document_url: business_verification_screen.dart (this is the
--     same content as 20260715000001_business_verification_columns.sql,
--     which failed because this table didn't exist yet — safe to
--     re-run after this, it's an idempotent ADD COLUMN IF NOT EXISTS)
--   - review_notes, verified_at, rejection_reason: admin_repository_impl.dart
--     approveVerification/rejectVerification
CREATE TABLE IF NOT EXISTS public.identity_verifications (
  id                    TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id               TEXT REFERENCES public.users(id),
  verification_type     TEXT NOT NULL,
  government_id_type    TEXT DEFAULT '',
  government_id_number  TEXT DEFAULT '',
  government_id_front_url TEXT,
  government_id_back_url  TEXT,
  selfie_photo_url      TEXT,
  live_face_video_url   TEXT,
  face_match_score      NUMERIC(5,2),
  liveness_score        NUMERIC(5,2),
  verification_status   TEXT DEFAULT 'pending',
  review_notes          TEXT,
  verified_by           TEXT,
  verified_at           TIMESTAMPTZ,
  rejection_reason      TEXT,
  created_at            TIMESTAMPTZ DEFAULT NOW(),
  updated_at            TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.identity_verifications ADD COLUMN IF NOT EXISTS business_name TEXT;
ALTER TABLE public.identity_verifications ADD COLUMN IF NOT EXISTS business_location TEXT;
ALTER TABLE public.identity_verifications ADD COLUMN IF NOT EXISTS business_registration_number TEXT;
ALTER TABLE public.identity_verifications ADD COLUMN IF NOT EXISTS business_document_url TEXT;

CREATE INDEX IF NOT EXISTS idx_idv_user ON public.identity_verifications(user_id);
CREATE INDEX IF NOT EXISTS idx_idv_status ON public.identity_verifications(verification_status);
CREATE INDEX IF NOT EXISTS idx_idv_type ON public.identity_verifications(verification_type);

ALTER TABLE public.identity_verifications ENABLE ROW LEVEL SECURITY;

-- Owner submits (INSERT) and can see their own submission's status; nobody
-- outside admin ever updates a row here except the submitter creating a new
-- one (no self-service edit flow exists in lib/, so no owner UPDATE policy).
DROP POLICY IF EXISTS "Allow public read" ON public.identity_verifications;
DROP POLICY IF EXISTS "Allow insert" ON public.identity_verifications;
DROP POLICY IF EXISTS "Allow update" ON public.identity_verifications;
DROP POLICY IF EXISTS "identity_verifications_owner_insert" ON public.identity_verifications;
CREATE POLICY "identity_verifications_owner_insert" ON public.identity_verifications FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_uid());
DROP POLICY IF EXISTS "identity_verifications_owner_read" ON public.identity_verifications;
CREATE POLICY "identity_verifications_owner_read" ON public.identity_verifications FOR SELECT TO authenticated
  USING (user_id = public.current_uid() OR public.is_admin());
DROP POLICY IF EXISTS "identity_verifications_admin_update" ON public.identity_verifications;
CREATE POLICY "identity_verifications_admin_update" ON public.identity_verifications FOR UPDATE TO authenticated
  USING (public.is_admin());
