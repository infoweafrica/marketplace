-- Adds soft-delete support so the in-app "Delete Account" flow has
-- somewhere real to write to, instead of being a no-op placeholder.
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_users_deleted_at ON public.users(deleted_at);
