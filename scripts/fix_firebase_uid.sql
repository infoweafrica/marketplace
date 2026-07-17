-- Add firebase_uid column to users table
-- This allows Firebase UIDs (text) to coexist with the UUID primary key

-- 1. Add the firebase_uid column
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS firebase_uid text UNIQUE;

-- 2. Create an index for fast lookups
CREATE INDEX IF NOT EXISTS idx_users_firebase_uid ON public.users(firebase_uid);

-- 3. Backfill existing users: copy their UUID id into firebase_uid
-- (This is a temporary measure - new users will have proper Firebase UIDs)
UPDATE public.users SET firebase_uid = id WHERE firebase_uid IS NULL;

-- 4. Verify
SELECT 'firebase_uid column added' AS status;
SELECT id, firebase_uid, display_name FROM public.users LIMIT 5;