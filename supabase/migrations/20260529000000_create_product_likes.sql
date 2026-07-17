-- Create product_likes table for the marketplace engagement system
create table if not exists public.product_likes (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  user_id text not null,
  created_at timestamptz not null default now(),
  unique(product_id, user_id)
);

create index if not exists product_likes_product_id_idx
on public.product_likes (product_id, created_at desc);

create index if not exists product_likes_user_id_idx
on public.product_likes (user_id, created_at desc);

alter table public.product_likes enable row level security;

drop policy if exists "Users can read their own likes" on public.product_likes;
create policy "Users can read their own likes"
on public.product_likes
for select
using (auth.uid()::text = user_id);

drop policy if exists "Users can like products" on public.product_likes;
create policy "Users can like products"
on public.product_likes
for insert
with check (auth.uid()::text = user_id);

drop policy if exists "Users can unlike products" on public.product_likes;
create policy "Users can unlike products"
on public.product_likes
for delete
using (auth.uid()::text = user_id);

-- Allow sellers to read like counts on their products (public read on product_likes for count purposes)
drop policy if exists "Anyone can read product likes" on public.product_likes;
create policy "Anyone can read product likes"
on public.product_likes
for select
using (true);