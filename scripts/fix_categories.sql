-- Fix categories table to use slug strings as IDs instead of UUIDs
-- This matches what the Flutter app expects (e.g. 'electronics', 'vehicles', etc.)

-- 1. Drop the foreign key constraint on products.category_id
ALTER TABLE public.products DROP CONSTRAINT IF EXISTS products_category_id_fkey;

-- 2. Update existing categories to use slug IDs
UPDATE public.categories SET id = 'electronics' WHERE name = 'Electronics';
UPDATE public.categories SET id = 'vehicles' WHERE name = 'Vehicles';
UPDATE public.categories SET id = 'fashion' WHERE name = 'Fashion';
UPDATE public.categories SET id = 'home-garden' WHERE name = 'Home & Garden';
UPDATE public.categories SET id = 'health-beauty' WHERE name = 'Health & Beauty';
UPDATE public.categories SET id = 'phones-tablets' WHERE name = 'Phones & Tablets';
UPDATE public.categories SET id = 'services' WHERE name = 'Services';
UPDATE public.categories SET id = 'furniture' WHERE name = 'Furniture';
UPDATE public.categories SET id = 'sports-outdoors' WHERE name = 'Sports & Outdoors';
UPDATE public.categories SET id = 'books-stationery' WHERE name = 'Books & Stationery';

-- 3. Change the id column type from UUID to TEXT
ALTER TABLE public.categories ALTER COLUMN id TYPE TEXT USING id::TEXT;

-- 4. Remove the UUID default
ALTER TABLE public.categories ALTER COLUMN id DROP DEFAULT;

-- 5. Re-add the foreign key constraint (now pointing to TEXT IDs)
ALTER TABLE public.products 
  ADD CONSTRAINT products_category_id_fkey 
  FOREIGN KEY (category_id) REFERENCES public.categories(id);

-- 6. Verify
SELECT 'Categories fixed' AS status;
SELECT id, name FROM public.categories ORDER BY name;