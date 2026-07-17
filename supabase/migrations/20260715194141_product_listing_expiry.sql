ALTER TABLE public.products ADD COLUMN IF NOT EXISTS expires_at TIMESTAMP WITH TIME ZONE DEFAULT (CURRENT_TIMESTAMP + INTERVAL '30 days');
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS auto_renewed BOOLEAN NOT NULL DEFAULT false;
CREATE INDEX IF NOT EXISTS idx_products_expires_at ON public.products(expires_at);
