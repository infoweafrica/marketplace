-- WeAfricaUser.nationalIdUrl (used by the profile-completion checklist's
-- id_verification step, alongside id_verified) has never had a backing
-- column — this only became visible after id_verified's own admin-approval
-- wiring was fixed. Add it, and admin_repository_impl.dart's
-- approveVerification() now copies the submitted government ID photo URL
-- here on approval.
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS national_id_url TEXT;
