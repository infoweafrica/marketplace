create table if not exists product_reports (
  id uuid primary key default gen_random_uuid(),

  product_id text not null,
  reporter_id text,

  reason text not null,
  description text,

  status text default 'pending',

  reviewed_by text,
  reviewed_at timestamptz,

  created_at timestamptz default now()
);

create index if not exists idx_product_reports_product
on product_reports(product_id);

create index if not exists idx_product_reports_status
on product_reports(status);
