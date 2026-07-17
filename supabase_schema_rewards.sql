-- ============================================================
-- WeAfrica Marketplace — Rewards & Gamification
-- Coins, daily rewards, referral system, boost credits
-- ============================================================

-- ─── Coins / Wallet Rewards ──────────────────────────────────
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS coin_balance INTEGER DEFAULT 0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS total_coins_earned INTEGER DEFAULT 0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS daily_login_streak INTEGER DEFAULT 0;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS last_daily_reward_at TIMESTAMPTZ;

-- ─── Coin Transactions ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.coin_transactions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  amount          INTEGER NOT NULL,
  transaction_type TEXT NOT NULL, -- earned, spent, expired, bonus, referral, adjustment
  source          TEXT DEFAULT '', -- 'daily_login', 'sale_bonus', 'referral', 'achievement', 'admin_grant'
  description     TEXT DEFAULT '',
  reference_id    TEXT, -- order_id, badge_id, referral_id
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_coin_transactions_user ON public.coin_transactions(user_id);

-- ─── Daily Rewards Configuration ─────────────────────────────
CREATE TABLE IF NOT EXISTS public.daily_rewards (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  day_number      INTEGER NOT NULL, -- 1-30
  coin_reward     INTEGER DEFAULT 10,
  bonus_type      TEXT, -- 'boost_credit', 'free_product_listing', 'discount_coupon'
  bonus_amount    INTEGER DEFAULT 0,
  bonus_description TEXT DEFAULT '',
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(day_number)
);

-- Seed daily rewards (30-day cycle)
INSERT INTO public.daily_rewards (day_number, coin_reward, bonus_type, bonus_amount, bonus_description) VALUES
  (1,  10,  NULL,               0,   'Day 1'),
  (2,  10,  NULL,               0,   'Day 2'),
  (3,  15,  NULL,               0,   'Day 3'),
  (4,  10,  NULL,               0,   'Day 4'),
  (5,  10,  'boost_credit',     1,   'Free Boost Credit'),
  (6,  10,  NULL,               0,   'Day 6'),
  (7,  25,  'discount_coupon',  5,   '5% Discount Coupon'),
  (8,  10,  NULL,               0,   'Day 8'),
  (9,  15,  NULL,               0,   'Day 9'),
  (10, 20,  NULL,               0,   'Day 10 - Bonus!'),
  (11, 10,  NULL,               0,   'Day 11'),
  (12, 10,  NULL,               0,   'Day 12'),
  (13, 10,  NULL,               0,   'Day 13'),
  (14, 30,  'boost_credit',     2,   '2 Free Boost Credits'),
  (15, 15,  NULL,               0,   'Day 15'),
  (16, 10,  NULL,               0,   'Day 16'),
  (17, 10,  NULL,               0,   'Day 17'),
  (18, 10,  NULL,               0,   'Day 18'),
  (19, 10,  NULL,               0,   'Day 19'),
  (20, 10,  NULL,               0,   'Day 20'),
  (21, 50,  'discount_coupon',  10,  '10% Discount Coupon'),
  (22, 10,  NULL,               0,   'Day 22'),
  (23, 10,  NULL,               0,   'Day 23'),
  (24, 10,  NULL,               0,   'Day 24'),
  (25, 10,  NULL,               0,   'Day 25'),
  (26, 15,  NULL,               0,   'Day 26'),
  (27, 10,  NULL,               0,   'Day 27'),
  (28, 10,  NULL,               0,   'Day 28'),
  (29, 10,  NULL,               0,   'Day 29'),
  (30, 100, 'boost_credit',     3,   '3 Free Boost Credits + 100 Coins')
ON CONFLICT (day_number) DO NOTHING;

-- ─── Boost Credits (for product promotions) ──────────────────
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS boost_credits INTEGER DEFAULT 0;

CREATE TABLE IF NOT EXISTS public.boost_credit_transactions (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  user_id         TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  amount          INTEGER NOT NULL,
  transaction_type TEXT NOT NULL, -- earned, spent, expired
  source          TEXT DEFAULT '', -- 'daily_reward', 'achievement', 'purchase', 'admin_grant'
  promotion_id    TEXT, -- reference to product_promotions
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ─── Referral System ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.referrals (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  referrer_id     TEXT REFERENCES public.users(id),
  referred_id     TEXT REFERENCES public.users(id),
  referral_code   TEXT NOT NULL,
  status          TEXT DEFAULT 'pending', -- pending, joined, verified, rewarded
  reward_given    BOOLEAN DEFAULT FALSE,
  reward_coins    INTEGER DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(referred_id) -- each user can only be referred once
);

ALTER TABLE public.users ADD COLUMN IF NOT EXISTS referral_code TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS total_referrals INTEGER DEFAULT 0;

-- Generate unique referral codes for existing users
-- UPDATE public.users SET referral_code = 'WEAF' || UPPER(SUBSTRING(id, 1, 8)) WHERE referral_code IS NULL;

-- ─── Sales Streaks ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.sales_streaks (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id) ON DELETE CASCADE,
  current_streak  INTEGER DEFAULT 0,
  longest_streak  INTEGER DEFAULT 0,
  last_sale_date  DATE,
  streak_bonus_coins INTEGER DEFAULT 0,
  updated_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(seller_id)
);

-- ─── Top Seller of the Week ─────────────────────────────────
CREATE TABLE IF NOT EXISTS public.top_seller_awards (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id),
  seller_name     TEXT DEFAULT '',
  country_code    TEXT DEFAULT 'KE',
  week_number     INTEGER NOT NULL, -- ISO week number
  year            INTEGER NOT NULL,
  rank            INTEGER DEFAULT 0,
  total_sales     INTEGER DEFAULT 0,
  total_revenue   NUMERIC(14,2) DEFAULT 0,
  reward_coins    INTEGER DEFAULT 0,
  awarded_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_top_seller_week ON public.top_seller_awards(year, week_number);