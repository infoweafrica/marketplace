-- Profile photo upload has been failing with "PROFILE_UPLOAD_ERROR:
-- ServerException: Bucket not found (status: 400)" because the 'avatars'
-- Storage bucket was designed against (lib/.../profile_photo_screen.dart
-- uploads to bucket: 'avatars') but never actually provisioned — no
-- migration ever created it. Same root cause as the earlier
-- job_seeker_profiles bug: code shipped ahead of the infra it depends on.
-- ON CONFLICT DO NOTHING makes this safe to run whether the buckets exist
-- already or not. 'products' is re-asserted too since it's the other
-- bucket this app depends on and was never provisioned via migration either.
-- These policies call public.current_uid(), which reads the JWT 'sub' claim
-- as text directly — auth.uid() casts sub to ::uuid and errors on Firebase's
-- non-UUID user ids. Defined here (idempotent CREATE OR REPLACE) so this file
-- doesn't depend on run order relative to 20260715000003_27table_rls_rewrite.sql.
CREATE OR REPLACE FUNCTION public.current_uid() RETURNS TEXT
LANGUAGE sql STABLE
AS $sql$
  SELECT NULLIF(auth.jwt()->>'sub', '');
$sql$;

INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public)
VALUES ('products', 'products', true)
ON CONFLICT (id) DO NOTHING;

-- storage.objects ships with RLS already enabled by Supabase and is owned
-- by the supabase_storage_admin role — running ALTER TABLE ... ENABLE ROW
-- LEVEL SECURITY here fails with "must be owner of table objects" even for
-- the postgres role. It's redundant anyway, so it's omitted; CREATE POLICY
-- itself does not require table ownership.

-- Both buckets hold public-facing marketplace/profile images.
DROP POLICY IF EXISTS "avatars_products_public_read" ON storage.objects;
CREATE POLICY "avatars_products_public_read" ON storage.objects
  FOR SELECT
  USING (bucket_id IN ('avatars', 'products'));

-- profile_photo_screen.dart uploads to 'profile_photos/<uid>_<timestamp>.jpg'
-- (uid is a filename prefix, not a folder) — match ownership on that prefix.
DROP POLICY IF EXISTS "avatars_owner_write" ON storage.objects;
CREATE POLICY "avatars_owner_write" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND name LIKE 'profile_photos/' || public.current_uid() || '_%'
  );

DROP POLICY IF EXISTS "avatars_owner_delete" ON storage.objects;
CREATE POLICY "avatars_owner_delete" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'avatars'
    AND name LIKE 'profile_photos/' || public.current_uid() || '_%'
  );

-- Both upload paths send x-upsert: true, which can hit UPDATE not just
-- INSERT when overwriting an existing object at the same path.
DROP POLICY IF EXISTS "avatars_owner_update" ON storage.objects;
CREATE POLICY "avatars_owner_update" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'avatars'
    AND name LIKE 'profile_photos/' || public.current_uid() || '_%'
  )
  WITH CHECK (
    bucket_id = 'avatars'
    AND name LIKE 'profile_photos/' || public.current_uid() || '_%'
  );

-- supabase_storage_datasource.dart (product images) uploads to
-- 'products/<uid>/<productId>/image_<n>_<timestamp>.<ext>' — folder
-- segment 2 is the owner's uid.
DROP POLICY IF EXISTS "products_owner_write" ON storage.objects;
CREATE POLICY "products_owner_write" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'products'
    AND (storage.foldername(name))[2] = public.current_uid()
  );

DROP POLICY IF EXISTS "products_owner_delete" ON storage.objects;
CREATE POLICY "products_owner_delete" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'products'
    AND (storage.foldername(name))[2] = public.current_uid()
  );

DROP POLICY IF EXISTS "products_owner_update" ON storage.objects;
CREATE POLICY "products_owner_update" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'products'
    AND (storage.foldername(name))[2] = public.current_uid()
  )
  WITH CHECK (
    bucket_id = 'products'
    AND (storage.foldername(name))[2] = public.current_uid()
  );
