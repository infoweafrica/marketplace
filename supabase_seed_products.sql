-- WeAfrica Marketplace — Malawi Launch Seed Data
-- Run in Supabase SQL Editor AFTER supabase_schema.sql

-- Create Malawi test sellers
INSERT INTO public.users (id, phone_number, display_name, email, role, country_code, currency_code, is_verified)
VALUES ('seller-mw-01', '+265888123456', 'Malawi Crafts Co', 'crafts@malawi.mw', 'seller', 'MW', 'MWK', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.users (id, phone_number, display_name, email, role, country_code, currency_code, is_verified)
VALUES ('seller-mw-02', '+265999654321', 'Lilongwe Electronics', 'shop@llelec.mw', 'seller', 'MW', 'MWK', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.users (id, phone_number, display_name, email, role, country_code, currency_code, is_verified)
VALUES ('seller-mw-03', '+265111777888', 'Mzuzu Fashions', 'style@mzuzufashion.mw', 'seller', 'MW', 'MWK', true)
ON CONFLICT (id) DO NOTHING;

-- Seed Malawi products (MWK currency, MW country code, approved)
INSERT INTO public.products (name, description, price, currency, image_urls, category_id, category_name, seller_id, seller_name, stock_quantity, is_available, moderation_status, location, country_code)
VALUES
(
  'Handwoven Malawi Basket',
  'Beautiful traditional basket handcrafted by artisans in Lilongwe. Perfect for home decor or storage. Each piece is unique.',
  8500, 'MWK',
  '["https://images.unsplash.com/photo-1610701596007-11502861dc5a?w=400"]',
  'home-garden', 'Home & Garden',
  'seller-mw-01', 'Malawi Crafts Co',
  25, true, 'approved',
  'Lilongwe', 'MW'
),
(
  'Organic Macadamia Nuts 500g',
  'Premium Malawi-grown macadamia nuts. Dry roasted, lightly salted. Rich in healthy fats and protein.',
  4500, 'MWK',
  '["https://images.unsplash.com/photo-1600189020846-13f2ab4a7a06?w=400"]',
  'food-drinks', 'Food & Drinks',
  'seller-mw-01', 'Malawi Crafts Co',
  100, true, 'approved',
  'Blantyre', 'MW'
),
(
  'Moringa Powder 250g',
  'Pure organic moringa leaf powder from Malawi. Rich in vitamins A, C, and calcium. Supports immunity and energy.',
  3200, 'MWK',
  '["https://images.unsplash.com/photo-1615485290382-441e4d049cb5?w=400"]',
  'health-beauty', 'Health & Beauty',
  'seller-mw-01', 'Malawi Crafts Co',
  200, true, 'approved',
  'Mzuzu', 'MW'
),
(
  'Wooden Phone Stand',
  'Hand-carved wooden phone stand from Malawi timber. Fits all smartphones. Each piece is one of a kind.',
  1800, 'MWK',
  '["https://images.unsplash.com/photo-1586953208448-b95a79798f07?w=400"]',
  'home-garden', 'Home & Garden',
  'seller-mw-01', 'Malawi Crafts Co',
  30, true, 'approved',
  'Lilongwe', 'MW'
),
(
  'Samsung Galaxy A15 - Malawi',
  'Brand new Samsung Galaxy A15. 128GB storage, 5000mAh battery. 1 year local warranty. Available in Malawi.',
  220000, 'MWK',
  '["https://images.unsplash.com/photo-1610945265064-0e34e5519bbf?w=400"]',
  'electronics', 'Electronics',
  'seller-mw-02', 'Lilongwe Electronics',
  15, true, 'approved',
  'Lilongwe', 'MW'
),
(
  'Wireless Bluetooth Earbuds',
  'Premium sound quality, 36hr battery life, IPX5 waterproof. Available in Lilongwe and Blantyre.',
  35000, 'MWK',
  '["https://images.unsplash.com/photo-1590658268037-6bf12f032f09?w=400"]',
  'electronics', 'Electronics',
  'seller-mw-02', 'Lilongwe Electronics',
  50, true, 'approved',
  'Lilongwe', 'MW'
),
(
  'Chitenje Fabric – 2 Metres',
  'Traditional Malawian chitenje fabric. Vibrant patterns. Perfect for dresses, wraps, and home decor.',
  6500, 'MWK',
  '["https://images.unsplash.com/photo-1617957743186-ce20bb35599e?w=400"]',
  'fashion', 'Fashion',
  'seller-mw-03', 'Mzuzu Fashions',
  40, true, 'approved',
  'Mzuzu', 'MW'
),
(
  'Leather Sandals – Handmade',
  'Genuine leather sandals handmade in Malawi. Comfortable, durable, and stylish for everyday wear.',
  12500, 'MWK',
  '["https://images.unsplash.com/photo-1548036328-c9fa89d128fa?w=400"]',
  'fashion', 'Fashion',
  'seller-mw-03', 'Mzuzu Fashions',
  20, true, 'approved',
  'Mzuzu', 'MW'
),
(
  'Malawi Coffee Beans 500g',
  'Single-origin Arabica coffee from the Misuku Hills. Medium roast. Smooth with citrus notes.',
  7800, 'MWK',
  '["https://images.unsplash.com/photo-1559056199-641a0ac8b55e?w=400"]',
  'food-drinks', 'Food & Drinks',
  'seller-mw-01', 'Malawi Crafts Co',
  60, true, 'approved',
  'Mzuzu', 'MW'
),
(
  'Groundnuts (Peanuts) 1kg',
  'Fresh Malawi groundnuts. Raw, unsalted. Perfect for making peanut butter or snacks.',
  2200, 'MWK',
  '["https://images.unsplash.com/photo-1598289431512-b97b0917aff8?w=400"]',
  'food-drinks', 'Food & Drinks',
  'seller-mw-01', 'Malawi Crafts Co',
  150, true, 'approved',
  'Blantyre', 'MW'
);