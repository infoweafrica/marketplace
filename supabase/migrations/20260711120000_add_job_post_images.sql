ALTER TABLE public.job_posts ADD COLUMN IF NOT EXISTS image_urls jsonb DEFAULT '[]'::jsonb;
