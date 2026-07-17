-- Add sponsored product and admin control columns to products table
ALTER TABLE products
ADD COLUMN IF NOT EXISTS admin_status text DEFAULT 'pending',
ADD COLUMN IF NOT EXISTS is_sponsored boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS sponsored_until timestamptz,
ADD COLUMN IF NOT EXISTS sponsored_priority int DEFAULT 0,
ADD COLUMN IF NOT EXISTS sponsored_by_admin boolean DEFAULT false;

-- Index for admin queries on sponsored products
CREATE INDEX IF NOT EXISTS idx_products_is_sponsored ON products (is_sponsored) WHERE is_sponsored = true;
CREATE INDEX IF NOT EXISTS idx_products_sponsored_until ON products (sponsored_until) WHERE sponsored_until IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_products_admin_status ON products (admin_status);