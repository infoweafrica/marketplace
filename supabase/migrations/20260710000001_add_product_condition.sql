-- Adds the product condition field. The add-product screen already had a
-- New/Used - Like New/Used - Good/Used - Fair picker in its UI, but it only
-- fed the AI description generator and was never actually saved — every
-- product was implicitly "New" in the database regardless of what the
-- seller picked. This makes it a real, persisted column so the Secondhand
-- Market section on the home screen can query real data instead of
-- guessing from product name/category text.

ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS condition TEXT NOT NULL DEFAULT 'New'
  CHECK (condition IN ('New', 'Used - Like New', 'Used - Good', 'Used - Fair'));

CREATE INDEX IF NOT EXISTS idx_products_condition ON public.products(condition)
  WHERE condition != 'New';
