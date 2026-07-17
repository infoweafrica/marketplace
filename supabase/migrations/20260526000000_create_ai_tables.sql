-- WeAfrica AI Seller Assistant
-- Creates tables for AI-powered product listing generation

-- 1. AI Generations log
create table if not exists public.ai_generations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  product_id text,
  type text not null check (type in ('product_listing', 'title', 'description', 'social_post', 'hashtags')),
  input jsonb not null,
  output jsonb,
  tokens_used int default 0,
  created_at timestamptz default now()
);

-- 2. AI Credits per seller
create table if not exists public.ai_credits (
  user_id uuid primary key references auth.users(id) on delete cascade,
  credits int not null default 3,
  updated_at timestamptz default now()
);

-- 3. Seller Subscriptions (monetization)
create table if not exists public.seller_subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  plan text not null default 'free' check (plan in ('free', 'premium', 'business')),
  status text not null default 'active' check (status in ('active', 'inactive', 'cancelled')),
  ai_monthly_limit int not null default 3,
  created_at timestamptz default now()
);

-- RLS: Enable row-level security
alter table public.ai_generations enable row level security;
alter table public.ai_credits enable row level security;
alter table public.seller_subscriptions enable row level security;

-- Drop existing policies so migration can be rerun safely
drop policy if exists "Users can view own AI generations" on public.ai_generations;
drop policy if exists "Users can insert own AI generations" on public.ai_generations;
drop policy if exists "Users can view own AI credits" on public.ai_credits;
drop policy if exists "Users can update own AI credits" on public.ai_credits;
drop policy if exists "Users can view own subscription" on public.seller_subscriptions;
drop policy if exists "Service role can manage ai_generations" on public.ai_generations;
drop policy if exists "Service role can manage ai_credits" on public.ai_credits;
drop policy if exists "Service role can manage seller_subscriptions" on public.seller_subscriptions;

-- RLS policies: Users can only access their own records
create policy "Users can view own AI generations"
  on public.ai_generations for select
  using (auth.uid() = user_id);

create policy "Users can insert own AI generations"
  on public.ai_generations for insert
  with check (auth.uid() = user_id);

create policy "Users can view own AI credits"
  on public.ai_credits for select
  using (auth.uid() = user_id);

create policy "Users can update own AI credits"
  on public.ai_credits for update
  using (auth.uid() = user_id);

create policy "Users can view own subscription"
  on public.seller_subscriptions for select
  using (auth.uid() = user_id);

-- Allow the edge function service role to bypass RLS
create policy "Service role can manage ai_generations"
  on public.ai_generations for all
  using (true)
  with check (true);

create policy "Service role can manage ai_credits"
  on public.ai_credits for all
  using (true)
  with check (true);

create policy "Service role can manage seller_subscriptions"
  on public.seller_subscriptions for all
  using (true)
  with check (true);

-- Index for performance
create index if not exists idx_ai_generations_user_id on public.ai_generations(user_id);
create index if not exists idx_ai_credits_user_id on public.ai_credits(user_id);
create index if not exists idx_seller_subscriptions_user_id on public.seller_subscriptions(user_id);

drop policy if exists "Users can view own AI generations" on public.ai_generations;
drop policy if exists "Users can insert own AI generations" on public.ai_generations;
drop policy if exists "Users can view own AI credits" on public.ai_credits;
drop policy if exists "Users can view own seller subscription" on public.seller_subscriptions;
