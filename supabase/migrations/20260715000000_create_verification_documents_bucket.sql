-- The ID verification and business verification pipelines have been fully
-- broken end-to-end: id_verification_screen.dart and
-- business_verification_screen.dart upload to a Storage bucket named
-- 'verification-documents', but no migration ever created that bucket (only
-- 'avatars' and 'products' were ever provisioned). Every submission failed
-- at the upload step with "Bucket not found" before any document ever
-- reached identity_verifications. Same root cause as the earlier
-- avatars-bucket bug (20260714160000): code shipped ahead of its infra.
--
-- On top of that, RLS_HARDENING's "storage_verification_owner_only" policy
-- was written against the bucket id 'verification-docs' (no "uments"
-- suffix) — a typo that never matched the real bucket name the app
-- actually uses, so it never protected anything either.
--
-- These documents are government ID scans and business registration
-- paperwork — genuinely sensitive — so unlike avatars/products this bucket
-- is created private (public: false). Only the uploading owner or an admin
-- (public.is_admin()) can read an object back.
INSERT INTO storage.buckets (id, name, public)
VALUES ('verification-documents', 'verification-documents', false)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "storage_verification_owner_only" ON storage.objects;

-- SupabaseStorageDataSource.uploadImage() hardcodes the path prefix
-- "products/<firebaseUid>/<id>/..." regardless of which bucket it's given
-- (see lib/src/core/storage/supabase_storage_datasource.dart), so the owner
-- uid is folder segment [2], not [1] — matching the existing
-- products_owner_write/delete convention used for the 'products' bucket.
DROP POLICY IF EXISTS "verification_docs_owner_insert" ON storage.objects;
CREATE POLICY "verification_docs_owner_insert" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'verification-documents'
    AND (storage.foldername(name))[2] = public.current_uid()
  );

DROP POLICY IF EXISTS "verification_docs_owner_or_admin_read" ON storage.objects;
CREATE POLICY "verification_docs_owner_or_admin_read" ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'verification-documents'
    AND ((storage.foldername(name))[2] = public.current_uid() OR public.is_admin())
  );

DROP POLICY IF EXISTS "verification_docs_owner_delete" ON storage.objects;
CREATE POLICY "verification_docs_owner_delete" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'verification-documents'
    AND ((storage.foldername(name))[2] = public.current_uid() OR public.is_admin())
  );
