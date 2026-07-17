create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  reviewer_user_id text not null,
  reviewed_user_id text not null,
  order_id text,
  product_id text,
  rating integer not null check (rating >= 1 and rating <= 5),
  comment text,
  created_at timestamptz not null default now()
);

create index if not exists reviews_reviewed_user_id_idx
on public.reviews (reviewed_user_id, created_at desc);

create index if not exists reviews_reviewer_user_id_idx
on public.reviews (reviewer_user_id, created_at desc);

alter table public.reviews enable row level security;

drop policy if exists "Users can read reviews" on public.reviews;
create policy "Users can read reviews"
on public.reviews
for select
using (true);

drop policy if exists "Users can create reviews" on public.reviews;
create policy "Users can create reviews"
on public.reviews
for insert
with check (auth.uid()::text = reviewer_user_id);
