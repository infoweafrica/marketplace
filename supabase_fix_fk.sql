-- ============================================================
-- Fix: Drop ALL restrictive foreign key constraints
-- Run this in Supabase SQL Editor BEFORE supabase_seed_admin.sql
-- ============================================================

-- Product promotions FK
ALTER TABLE public.product_promotions DROP CONSTRAINT IF EXISTS product_promotions_product_id_fkey;
ALTER TABLE public.product_promotions DROP CONSTRAINT IF EXISTS product_promotions_seller_id_fkey;
ALTER TABLE public.product_promotions ALTER COLUMN product_id DROP NOT NULL;
ALTER TABLE public.product_promotions ALTER COLUMN seller_id DROP NOT NULL;

-- Job applications FK
ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_applicant_id_fkey;
ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_job_id_fkey;
ALTER TABLE public.job_applications ALTER COLUMN applicant_id DROP NOT NULL;
ALTER TABLE public.job_applications ALTER COLUMN job_id DROP NOT NULL;

-- Moderation queue FK
ALTER TABLE public.moderation_queue DROP CONSTRAINT IF EXISTS moderation_queue_reported_by_fkey;
ALTER TABLE public.moderation_queue ALTER COLUMN reported_by DROP NOT NULL;

-- Drivers FK
ALTER TABLE public.drivers DROP CONSTRAINT IF EXISTS drivers_user_id_fkey;
ALTER TABLE public.drivers ALTER COLUMN user_id DROP NOT NULL;

-- Platform revenue FKs
ALTER TABLE public.platform_revenue DROP CONSTRAINT IF EXISTS platform_revenue_order_id_fkey;
ALTER TABLE public.platform_revenue DROP CONSTRAINT IF EXISTS platform_revenue_user_id_fkey;
ALTER TABLE public.platform_revenue ALTER COLUMN order_id DROP NOT NULL;
ALTER TABLE public.platform_revenue ALTER COLUMN user_id DROP NOT NULL;

-- Seller payouts FK
ALTER TABLE public.seller_payouts DROP CONSTRAINT IF EXISTS seller_payouts_seller_id_fkey;
ALTER TABLE public.seller_payouts ALTER COLUMN seller_id DROP NOT NULL;

-- Subscriptions FK
ALTER TABLE public.subscriptions DROP CONSTRAINT IF EXISTS subscriptions_user_id_fkey;
ALTER TABLE public.subscriptions DROP CONSTRAINT IF EXISTS subscriptions_plan_id_fkey;
ALTER TABLE public.subscriptions ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE public.subscriptions ALTER COLUMN plan_id DROP NOT NULL;

-- Vehicles FK
ALTER TABLE public.vehicles DROP CONSTRAINT IF EXISTS vehicles_seller_id_fkey;
ALTER TABLE public.vehicles ALTER COLUMN seller_id DROP NOT NULL;

-- Job posts FK
ALTER TABLE public.job_posts DROP CONSTRAINT IF EXISTS job_posts_employer_id_fkey;
ALTER TABLE public.job_posts ALTER COLUMN employer_id DROP NOT NULL;

-- Job seekers FK
ALTER TABLE public.job_seekers DROP CONSTRAINT IF EXISTS job_seekers_user_id_fkey;
ALTER TABLE public.job_seekers ALTER COLUMN user_id DROP NOT NULL;

-- Employers FK
ALTER TABLE public.employers DROP CONSTRAINT IF EXISTS employers_user_id_fkey;
ALTER TABLE public.employers ALTER COLUMN user_id DROP NOT NULL;

-- Vehicle inquiries FK
ALTER TABLE public.vehicle_inquiries DROP CONSTRAINT IF EXISTS vehicle_inquiries_vehicle_id_fkey;
ALTER TABLE public.vehicle_inquiries DROP CONSTRAINT IF EXISTS vehicle_inquiries_buyer_id_fkey;
ALTER TABLE public.vehicle_inquiries ALTER COLUMN vehicle_id DROP NOT NULL;
ALTER TABLE public.vehicle_inquiries ALTER COLUMN buyer_id DROP NOT NULL;

-- Deliveries FK
ALTER TABLE public.deliveries DROP CONSTRAINT IF EXISTS deliveries_order_id_fkey;
ALTER TABLE public.deliveries DROP CONSTRAINT IF EXISTS deliveries_driver_id_fkey;
ALTER TABLE public.deliveries ALTER COLUMN order_id DROP NOT NULL;
ALTER TABLE public.deliveries ALTER COLUMN driver_id DROP NOT NULL;

-- Coupon redemptions FK
ALTER TABLE public.coupon_redemptions DROP CONSTRAINT IF EXISTS coupon_redemptions_coupon_id_fkey;
ALTER TABLE public.coupon_redemptions DROP CONSTRAINT IF EXISTS coupon_redemptions_user_id_fkey;
ALTER TABLE public.coupon_redemptions DROP CONSTRAINT IF EXISTS coupon_redemptions_order_id_fkey;
ALTER TABLE public.coupon_redemptions ALTER COLUMN coupon_id DROP NOT NULL;
ALTER TABLE public.coupon_redemptions ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE public.coupon_redemptions ALTER COLUMN order_id DROP NOT NULL;

-- Withdrawals FK
ALTER TABLE public.withdrawals DROP CONSTRAINT IF EXISTS withdrawals_user_id_fkey;
ALTER TABLE public.withdrawals ALTER COLUMN user_id DROP NOT NULL;