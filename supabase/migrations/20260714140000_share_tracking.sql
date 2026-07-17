-- Real share tracking: one row per share action, marked when the shared
-- link is actually opened, so "Share performance" in the app shows real
-- numbers instead of permanently-zero placeholders.
CREATE TABLE IF NOT EXISTS public.share_events (
  id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  product_id  TEXT REFERENCES public.products(id) ON DELETE CASCADE,
  shared_by   TEXT REFERENCES public.users(id),
  platform    TEXT NOT NULL, -- whatsapp_status, whatsapp_group, whatsapp_dm
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  clicked_at  TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_share_events_product ON public.share_events(product_id);

-- Generic, allowlisted counter increment for products.view_count /
-- products.share_count — %I identifier-quotes the column and the IN check
-- keeps this from ever touching an arbitrary column, so it's safe despite
-- taking a column name as input.
CREATE OR REPLACE FUNCTION public.increment_product_counter(
  p_product_id TEXT,
  p_column TEXT
) RETURNS void AS $$
BEGIN
  IF p_column NOT IN ('view_count', 'share_count') THEN
    RAISE EXCEPTION 'Unsupported counter column: %', p_column;
  END IF;

  EXECUTE format('UPDATE public.products SET %I = %I + 1 WHERE id = $1', p_column, p_column)
  USING p_product_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
