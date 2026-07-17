-- admin_repository_impl.dart's approveVerification() writes
-- users.business_verified = true when an admin approves a 'business' type
-- identity_verifications submission, and WeAfricaUser.businessVerified /
-- the profile-completion checklist both read it back — but the column was
-- never actually created on the live users table, so every business
-- verification approval has been failing outright.
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS business_verified BOOLEAN DEFAULT FALSE;
