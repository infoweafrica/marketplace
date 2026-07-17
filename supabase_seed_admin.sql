-- ============================================================
-- WeAfrica Marketplace — Admin Seed Data
-- Run in Supabase SQL Editor AFTER all schema files
-- Populates sample data for admin dashboard testing
-- ============================================================

-- ─── Seed Drivers ──────────────────────────────────────────
INSERT INTO public.drivers (id, user_id, name, phone_number, email, vehicle_type, vehicle_plate, is_active, is_online, rating, total_deliveries, successful_deliveries, country_code, city)
VALUES
('driver-01', 'seller-mw-01', 'James Banda', '+265888111222', 'james@delivery.mw', 'motorcycle', 'MW-1234', true, true, 4.8, 156, 142, 'MW', 'Lilongwe'),
('driver-02', 'seller-mw-02', 'Grace Phiri', '+265999333444', 'grace@delivery.mw', 'car', 'MW-5678', true, true, 4.9, 89, 85, 'MW', 'Blantyre'),
('driver-03', 'seller-mw-03', 'Peter Mwale', '+265111555666', 'peter@delivery.mw', 'motorcycle', 'MW-9012', true, false, 4.5, 42, 35, 'MW', 'Mzuzu'),
('driver-04', NULL, 'Faith Chirwa', '+265888777888', 'faith@delivery.mw', 'bicycle', NULL, true, true, 4.7, 28, 26, 'MW', 'Lilongwe'),
('driver-05', NULL, 'David Nkhoma', '+265999888999', 'david@delivery.mw', 'van', 'MW-3456', false, false, 3.9, 12, 7, 'MW', 'Blantyre')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Advertisements ──────────────────────────────────
INSERT INTO public.advertisements (id, title, image_url, target_url, advertiser_name, placement, country_code, start_date, end_date, budget, daily_budget, clicks, impressions, status)
VALUES
('ad-01', 'Shop Malawi Crafts', 'https://images.unsplash.com/photo-1610701596007-11502861dc5a?w=400', 'https://weafrica.app/shop/crafts', 'Malawi Crafts Co', 'home_banner', 'MW', CURRENT_DATE, CURRENT_DATE + INTERVAL '30 days', 50000, 2000, 145, 3200, 'active'),
('ad-02', 'Best Electronics Deals', 'https://images.unsplash.com/photo-1610945265064-0e34e5519bbf?w=400', 'https://weafrica.app/shop/electronics', 'Lilongwe Electronics', 'search_banner', 'MW', CURRENT_DATE, CURRENT_DATE + INTERVAL '15 days', 30000, 2000, 67, 1800, 'active'),
('ad-03', 'Mzuzu Fashion Week', 'https://images.unsplash.com/photo-1617957743186-ce20bb35599e?w=400', 'https://weafrica.app/shop/fashion', 'Mzuzu Fashions', 'category_banner', 'MW', CURRENT_DATE, CURRENT_DATE + INTERVAL '7 days', 15000, 1500, 23, 800, 'active'),
('ad-04', 'Splash Campaign Kenya', 'https://images.unsplash.com/photo-1559056199-641a0ac8b55e?w=400', 'https://weafrica.app', 'WeAfrica', 'splash_ad', 'KE', CURRENT_DATE, CURRENT_DATE + INTERVAL '14 days', 100000, 5000, 0, 0, 'pending')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Product Promotions ──────────────────────────────
INSERT INTO public.product_promotions (id, product_id, seller_id, promotion_type, amount_paid, currency, priority_score, status)
VALUES
('promo-01', 'product-01', 'seller-mw-01', 'homepage_featured', 5000, 'MWK', 200, 'active'),
('promo-02', 'product-02', 'seller-mw-01', 'search_boost', 3000, 'MWK', 150, 'active'),
('promo-03', 'product-03', 'seller-mw-02', 'category_top', 8000, 'MWK', 250, 'active')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Subscriptions ───────────────────────────────────
INSERT INTO public.subscriptions (id, user_id, plan_id, plan_name, status, billing_cycle, started_at, expires_at, amount_paid, currency, country_code)
VALUES
('sub-01', 'seller-mw-01', (SELECT id FROM public.subscription_plans WHERE name = 'pro_seller' LIMIT 1), 'Pro Seller', 'active', 'monthly', NOW() - INTERVAL '15 days', NOW() + INTERVAL '15 days', 1999, 'KES', 'MW'),
('sub-02', 'seller-mw-02', (SELECT id FROM public.subscription_plans WHERE name = 'basic_seller' LIMIT 1), 'Basic Seller', 'active', 'yearly', NOW() - INTERVAL '60 days', NOW() + INTERVAL '305 days', 0, 'KES', 'MW'),
('sub-03', 'seller-mw-03', (SELECT id FROM public.subscription_plans WHERE name = 'premium_shop' LIMIT 1), 'Premium Shop', 'active', 'monthly', NOW() - INTERVAL '5 days', NOW() + INTERVAL '25 days', 4999, 'KES', 'MW')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Platform Revenue ────────────────────────────────
INSERT INTO public.platform_revenue (id, order_id, user_id, revenue_type, amount, currency, description, country_code, status)
VALUES
('rev-01', NULL, 'seller-mw-01', 'subscription', 1999, 'KES', 'Pro Seller monthly subscription', 'MW', 'settled'),
('rev-02', NULL, 'seller-mw-03', 'subscription', 4999, 'KES', 'Premium Shop monthly subscription', 'MW', 'settled'),
('rev-03', NULL, 'seller-mw-01', 'promotion', 5000, 'MWK', 'Homepage featured product promotion', 'MW', 'settled'),
('rev-04', NULL, 'seller-mw-02', 'promotion', 3000, 'MWK', 'Search boost promotion', 'MW', 'settled'),
('rev-05', NULL, 'seller-mw-01', 'advertisement', 15000, 'MWK', 'Homepage banner ad - Malawi Crafts', 'MW', 'settled')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Seller Payouts ──────────────────────────────────
INSERT INTO public.seller_payouts (id, seller_id, amount, currency, payout_method, status, reference)
VALUES
('payout-01', 'seller-mw-01', 45000, 'MWK', 'mobile_money', 'completed', 'PAY-2026-001'),
('payout-02', 'seller-mw-02', 22000, 'MWK', 'mobile_money', 'pending', 'PAY-2026-002'),
('payout-03', 'seller-mw-03', 18500, 'MWK', 'bank_transfer', 'processing', 'PAY-2026-003')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Analytics Events ────────────────────────────────
INSERT INTO public.analytics_events (id, event_type, user_id, country_code, product_id, metadata, created_at)
VALUES
('ae-01', 'product_view', NULL, 'MW', NULL, '{"source":"homepage"}'::JSONB, NOW() - INTERVAL '1 hour'),
('ae-02', 'product_view', NULL, 'MW', NULL, '{"source":"search"}'::JSONB, NOW() - INTERVAL '2 hours'),
('ae-03', 'search', NULL, 'MW', NULL, '{"query":"macadamia"}'::JSONB, NOW() - INTERVAL '3 hours'),
('ae-04', 'click', NULL, 'MW', NULL, '{"target":"product_card"}'::JSONB, NOW() - INTERVAL '4 hours'),
('ae-05', 'signup', NULL, 'MW', NULL, '{"referral":"whatsapp"}'::JSONB, NOW() - INTERVAL '6 hours'),
('ae-06', 'listing_created', 'seller-mw-01', 'MW', NULL, '{"category":"crafts"}'::JSONB, NOW() - INTERVAL '12 hours'),
('ae-07', 'product_view', NULL, 'MW', NULL, '{"source":"category"}'::JSONB, NOW() - INTERVAL '1 day'),
('ae-08', 'product_view', NULL, 'KE', NULL, '{"source":"homepage"}'::JSONB, NOW() - INTERVAL '1 day'),
('ae-09', 'search', NULL, 'KE', NULL, '{"query":"phone"}'::JSONB, NOW() - INTERVAL '2 days'),
('ae-10', 'product_view', NULL, 'MW', NULL, '{"source":"search"}'::JSONB, NOW() - INTERVAL '2 days'),
('ae-11', 'share', NULL, 'MW', NULL, '{"platform":"whatsapp"}'::JSONB, NOW() - INTERVAL '3 days'),
('ae-12', 'signup', NULL, 'MW', NULL, '{"referral":"direct"}'::JSONB, NOW() - INTERVAL '4 days'),
('ae-13', 'listing_created', 'seller-mw-02', 'MW', NULL, '{"category":"electronics"}'::JSONB, NOW() - INTERVAL '5 days'),
('ae-14', 'product_view', NULL, 'MW', NULL, '{"source":"homepage"}'::JSONB, NOW() - INTERVAL '5 days'),
('ae-15', 'product_view', NULL, 'MW', NULL, '{"source":"homepage"}'::JSONB, NOW() - INTERVAL '6 days'),
('ae-16', 'search', NULL, 'MW', NULL, '{"query":"chitenje"}'::JSONB, NOW() - INTERVAL '6 days'),
('ae-17', 'signup', NULL, 'MW', NULL, '{"referral":"friend"}'::JSONB, NOW() - INTERVAL '6 days'),
('ae-18', 'product_view', NULL, 'MW', NULL, '{"source":"category"}'::JSONB, NOW() - INTERVAL '7 days'),
('ae-19', 'chat_started', NULL, 'MW', NULL, '{"product":"crafts"}'::JSONB, NOW() - INTERVAL '7 days'),
('ae-20', 'add_to_cart', NULL, 'MW', NULL, '{"value":8500}'::JSONB, NOW() - INTERVAL '7 days')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Moderation Queue ────────────────────────────────
INSERT INTO public.moderation_queue (id, target_type, target_id, reported_by, reason, description, status, created_at)
VALUES
('mod-01', 'product', 'product-01', NULL, 'suspicious_price', 'User reported this product price seems too high for the category', 'pending', NOW() - INTERVAL '2 hours'),
('mod-02', 'product', 'product-02', NULL, 'stolen_image', 'Image appears to be from another website', 'pending', NOW() - INTERVAL '1 day'),
('mod-03', 'user', 'seller-mw-03', NULL, 'suspicious_user', 'Multiple reports of this seller not responding', 'pending', NOW() - INTERVAL '2 days'),
('mod-04', 'product', 'product-03', NULL, 'wrong_category', 'Product listed in wrong category', 'pending', NOW() - INTERVAL '3 days')
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Vehicles ────────────────────────────────────────
INSERT INTO public.vehicles (id, seller_id, seller_name, title, description, make, model, year, mileage_km, condition, transmission, fuel_type, body_type, color, price, currency, country_code, location, moderation_status, is_featured)
VALUES
('veh-01', 'seller-mw-01', 'Malawi Crafts Co', 'Toyota Hilux 2018 Double Cab', 'Well maintained Toyota Hilux. Perfect for farm work and city driving. Full service history available.', 'Toyota', 'Hilux', 2018, 85000, 'used', 'manual', 'diesel', 'truck', 'White', 8500000, 'MWK', 'MW', 'Lilongwe', 'approved', true),
('veh-02', 'seller-mw-02', 'Lilongwe Electronics', 'Honda Fit 2019', 'Fuel efficient Honda Fit. Ideal city car. Low mileage, one owner.', 'Honda', 'Fit', 2019, 45000, 'used', 'automatic', 'petrol', 'hatchback', 'Blue', 4200000, 'MWK', 'MW', 'Lilongwe', 'approved', false),
('veh-03', 'seller-mw-03', 'Mzuzu Fashions', 'Nissan X-Trail 2020', 'Spacious SUV for family trips. 4WD, good condition, new tires.', 'Nissan', 'X-Trail', 2020, 62000, 'used', 'automatic', 'diesel', 'suv', 'Silver', 6800000, 'MWK', 'MW', 'Mzuzu', 'pending', false),
('veh-04', 'seller-mw-01', 'Malawi Crafts Co', 'Toyota Corolla 2021', 'Nearly new Toyota Corolla. Only 15000km. Still under warranty.', 'Toyota', 'Corolla', 2021, 15000, 'certified_preowned', 'automatic', 'petrol', 'sedan', 'Black', 9500000, 'MWK', 'MW', 'Blantyre', 'approved', true),
('veh-05', 'seller-mw-02', 'Lilongwe Electronics', 'Bajaj Boxer Motorcycle 2022', 'Reliable motorcycle for delivery or personal transport. 20000km.', 'Bajaj', 'Boxer', 2022, 20000, 'used', 'manual', 'petrol', 'motorcycle', 'Red', 850000, 'MWK', 'MW', 'Lilongwe', 'approved', false),
('veh-06', NULL, 'Private Seller', 'Suzuki Alto 2017', 'Budget car, great fuel economy. Some scratches but mechanically sound.', 'Suzuki', 'Alto', 2017, 95000, 'used', 'manual', 'petrol', 'hatchback', 'Green', 1800000, 'MWK', 'MW', 'Lilongwe', 'pending', false)
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Job Posts ───────────────────────────────────────
INSERT INTO public.job_posts (id, employer_id, company_name, title, description, salary, salary_min, salary_max, currency, location, job_type, category, skills, status, moderation_status, is_featured)
VALUES
('job-01', 'seller-mw-01', 'Malawi Crafts Co', 'Artisan / Crafts Maker', 'Looking for skilled artisans to create handmade crafts. Traditional skills required.', 'Negotiable', 80000, 150000, 'MWK', 'Lilongwe', 'full-time', 'Arts & Crafts', '["handcrafting","woodwork","weaving"]'::JSONB, 'active', 'approved', true),
('job-02', 'seller-mw-02', 'Lilongwe Electronics', 'Electronics Repair Technician', 'Repair and maintain smartphones, laptops, and electronics. 2+ years experience preferred.', '120000-180000', 120000, 180000, 'MWK', 'Lilongwe', 'full-time', 'Technology', '["electronics repair","soldering","diagnostics"]'::JSONB, 'active', 'approved', true),
('job-03', 'seller-mw-03', 'Mzuzu Fashions', 'Fashion Designer', 'Create new designs for our Malawi fashion line. Portfolio required.', '100000-150000', 100000, 150000, 'MWK', 'Mzuzu', 'full-time', 'Fashion', '["fashion design","pattern making","sewing"]'::JSONB, 'active', 'approved', false),
('job-04', 'seller-mw-02', 'Lilongwe Electronics', 'Sales Assistant (Part-time)', 'Weekend sales assistant for electronics shop. Good communication skills required.', '50000', 40000, 60000, 'MWK', 'Lilongwe', 'part-time', 'Sales', '["sales","customer service","basic computer skills"]'::JSONB, 'active', 'approved', false),
('job-05', NULL, 'Tech Start-up Malawi', 'Junior Software Developer', 'Build mobile apps for African markets. Remote work possible.', '200000-350000', 200000, 350000, 'MWK', 'Lilongwe', 'full-time', 'Technology', '["Flutter","Dart","Firebase","Git"]'::JSONB, 'pending', 'pending', false)
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Job Seekers ─────────────────────────────────────
INSERT INTO public.job_seekers (id, user_id, display_name, headline, summary, phone_number, email, location, country_code, skills, years_experience, education_level, education_detail, availability, preferred_job_types, expected_salary_min, expected_salary_max, salary_currency, cv_url, verification_level, is_featured, is_active)
VALUES
('seeker-01', NULL, 'Chimwemwe Banda', 'Experienced Wood Craftsman | 5+ Years', 'Skilled woodworker specializing in traditional Malawian crafts, furniture, and decorative items. Looking for full-time or contract work.', '+265888123001', 'chimwemwe@email.mw', 'Lilongwe', 'MW', '["woodworking","carving","furniture making","handicrafts"]'::JSONB, 5.5, 'diploma', 'Diploma in Fine Arts - University of Malawi', 'immediate', '["full-time","contract"]'::JSONB, 120000, 180000, 'MWK', NULL, 'verified', true, true),
('seeker-02', NULL, 'Thoko Chirwa', 'Electronics Engineer | BSc Engineering', 'Certified electronics repair technician with experience in smartphone, laptop, and appliance repair. Samsung and Apple certified.', '+265999123002', 'thoko@email.mw', 'Blantyre', 'MW', '["electronics repair","PCB diagnostics","soldering","microcontroller programming"]'::JSONB, 3.0, 'bachelors', 'BSc Electrical Engineering - Malawi Polytechnic', '2_weeks', '["full-time"]'::JSONB, 150000, 220000, 'MWK', NULL, 'verified', false, true),
('seeker-03', NULL, 'Mphatso Phiri', 'Fashion Designer & Tailor', 'Creative fashion designer with experience in traditional African prints and modern fashion. Own sewing machine. Portfolio available.', '+265111123003', 'mphatso@email.mw', 'Mzuzu', 'MW', '["fashion design","tailoring","pattern making","embroidery","beadwork"]'::JSONB, 4.0, 'diploma', 'Diploma in Fashion Design', 'immediate', '["full-time","part-time","freelance"]'::JSONB, 100000, 160000, 'MWK', NULL, 'verified', false, true),
('seeker-04', NULL, 'Kondwani Mwale', 'Junior Software Developer | Flutter', 'Self-taught Flutter developer. Built 3 apps on Google Play. Looking for first professional role.', '+265888123004', 'kondwani@email.mw', 'Lilongwe', 'MW', '["Flutter","Dart","Firebase","Git","UI/UX"]'::JSONB, 1.5, 'bachelors', 'BSc Computer Science (ongoing) - Mzuzu University', 'immediate', '["full-time","internship"]'::JSONB, 80000, 120000, 'MWK', NULL, 'none', false, true),
('seeker-05', NULL, 'Tadala Nyirenda', 'Sales & Customer Service Professional', '5+ years experience in retail and customer service. Fluent in English, Chichewa, and basic Swahili.', '+265999123005', 'tadala@email.mw', 'Blantyre', 'MW', '["sales","customer service","inventory management","POS systems","Microsoft Office"]'::JSONB, 5.0, 'high_school', 'MSCE Certificate', 'immediate', '["full-time","part-time"]'::JSONB, 60000, 100000, 'MWK', NULL, 'none', false, true)
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Employers ───────────────────────────────────────
INSERT INTO public.employers (id, user_id, company_name, company_description, industry, company_size, website, country_code, city, is_verified, verification_level, total_jobs_posted, active_jobs, is_featured)
VALUES
('emp-01', 'seller-mw-01', 'Malawi Crafts Co', 'Authentic Malawian crafts and artisan products. Exporting to 5 countries. Supporting 200+ local artisans.', 'Arts & Crafts', '11-50', 'https://malawicrafts.mw', 'MW', 'Lilongwe', true, 'verified', 12, 3, true),
('emp-02', 'seller-mw-02', 'Lilongwe Electronics', 'Leading electronics retailer and repair center in Central Malawi. Authorized dealer for Samsung, Apple, and Huawei.', 'Electronics', '11-50', 'https://llelectronics.mw', 'MW', 'Lilongwe', true, 'verified', 8, 2, true),
('emp-03', 'seller-mw-03', 'Mzuzu Fashions', 'Contemporary African fashion brand. Traditional prints meet modern design. Shipping across Malawi.', 'Fashion', '1-10', 'https://mzuzufashion.mw', 'MW', 'Mzuzu', true, 'verified', 5, 1, false),
('emp-04', NULL, 'Tech Start-up Malawi', 'Building the next generation of African tech solutions. Focused on fintech and marketplace platforms.', 'Technology', '1-10', NULL, 'MW', 'Lilongwe', false, 'none', 3, 1, false),
('emp-05', NULL, 'Zomba Farms Ltd', 'Large-scale agricultural operation in southern Malawi. Growing macadamia, coffee, and tea.', 'Agriculture', '51-200', 'https://zombafarms.mw', 'MW', 'Zomba', false, 'none', 15, 5, false)
ON CONFLICT (id) DO NOTHING;

-- ─── Seed Job Applications ────────────────────────────────
INSERT INTO public.job_applications (id, job_id, applicant_id, applicant_name, email, phone_number, cv_url, cover_letter, message, status)
VALUES
('app-01', 'job-01', 'seeker-01', 'Chimwemwe Banda', 'chimwemwe@email.mw', '+265888123001', NULL, 'I have 5+ years experience in traditional Malawian woodworking. My portfolio includes furniture for major hotels in Lilongwe.', 'Available immediately. Can start this week.', 'pending'),
('app-02', 'job-02', 'seeker-02', 'Thoko Chirwa', 'thoko@email.mw', '+265999123002', NULL, 'Samsung and Apple certified repair technician. Currently working freelance but looking for a stable full-time role.', 'I can bring my own tools. Available in 2 weeks.', 'shortlisted'),
('app-03', 'job-03', 'seeker-03', 'Mphatso Phiri', 'mphatso@email.mw', '+265111123003', NULL, 'Excited about this opportunity! I specialize in African prints and modern fusion designs. I have my own sewing machine and can start immediately.', 'Portfolio available on request.', 'pending'),
('app-04', 'job-04', 'seeker-05', 'Tadala Nyirenda', 'tadala@email.mw', '+265999123005', NULL, 'I have 5 years of retail experience in Blantyre. Good with customers and POS systems.', 'Available for weekends as requested.', 'pending'),
('app-05', 'job-05', 'seeker-04', 'Kondwani Mwale', 'kondwani@email.mw', '+265888123004', NULL, 'I have built 3 Flutter apps on Google Play with 10k+ combined downloads. Looking for my first professional developer role.', 'GitHub portfolio available. Eager to learn and grow.', 'pending')
ON CONFLICT (id) DO NOTHING;

-- ─── Report: Verify seed count ───────────────────────────
DO $$
BEGIN
  RAISE NOTICE 'Seed data inserted:';
  RAISE NOTICE '  drivers: %', (SELECT COUNT(*) FROM public.drivers);
  RAISE NOTICE '  advertisements: %', (SELECT COUNT(*) FROM public.advertisements);
  RAISE NOTICE '  product_promotions: %', (SELECT COUNT(*) FROM public.product_promotions);
  RAISE NOTICE '  subscriptions: %', (SELECT COUNT(*) FROM public.subscriptions);
  RAISE NOTICE '  platform_revenue: %', (SELECT COUNT(*) FROM public.platform_revenue);
  RAISE NOTICE '  seller_payouts: %', (SELECT COUNT(*) FROM public.seller_payouts);
  RAISE NOTICE '  analytics_events: %', (SELECT COUNT(*) FROM public.analytics_events);
  RAISE NOTICE '  moderation_queue: %', (SELECT COUNT(*) FROM public.moderation_queue);
  RAISE NOTICE '  vehicles: %', (SELECT COUNT(*) FROM public.vehicles);
  RAISE NOTICE '  job_posts: %', (SELECT COUNT(*) FROM public.job_posts);
  RAISE NOTICE '  job_seekers: %', (SELECT COUNT(*) FROM public.job_seekers);
  RAISE NOTICE '  employers: %', (SELECT COUNT(*) FROM public.employers);
  RAISE NOTICE '  job_applications: %', (SELECT COUNT(*) FROM public.job_applications);
END $$;