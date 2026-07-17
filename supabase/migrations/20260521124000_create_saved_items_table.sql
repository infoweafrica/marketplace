create table if not exists public.saved_items (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  product_id text not null,
  product_name text,
  product_image text,
  seller_id text,
  seller_name text,
  price numeric,
  currency text default 'MWK',
  created_at timestamptz not null default now(),
  unique(user_id, product_id)
);

create index if not exists saved_items_user_id_idx
on public.saved_items (user_id, created_at desc);

alter table public.saved_items enable row level security;

drop policy if exists "Users can read their saved items" on public.saved_items;
create policy "Users can read their saved items"
on public.saved_items
for select
using (auth.uid()::text = user_id);

drop policy if exists "Users can save items" on public.saved_items;
create policy "Users can save items"
on public.saved_items
for insert
with check (auth.uid()::text = user_id);

drop policy if exists "Users can delete their saved items" on public.saved_items;
create policy "Users can delete their saved items"
on public.saved_items
for delete
using (auth.uid()::text = user_id);
