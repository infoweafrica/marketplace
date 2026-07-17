-- business_verification_screen.dart has been inserting business_name,
-- business_location and document_url into identity_verifications — none of
-- which are columns on that table (it only ever had the government-ID-shaped
-- columns from supabase_schema_trust.sql: government_id_front_url,
-- government_id_back_url, selfie_photo_url, etc). Every business
-- verification submission failed at the INSERT with a Postgres
-- "column ... does not exist" error, independent of the storage-bucket bug
-- fixed in the previous migration.
--
-- Business verification is a distinct shape of data (registration number +
-- certificate, not a government ID), so it gets its own columns rather than
-- overloading the government_id_* fields that seller/employer identity
-- verification already uses.
ALTER TABLE public.identity_verifications
  ADD COLUMN IF NOT EXISTS business_name TEXT,
  ADD COLUMN IF NOT EXISTS business_location TEXT,
  ADD COLUMN IF NOT EXISTS business_registration_number TEXT,
  ADD COLUMN IF NOT EXISTS business_document_url TEXT;
