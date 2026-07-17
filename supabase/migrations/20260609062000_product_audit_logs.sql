create table if not exists product_audit_logs (
  id uuid primary key default gen_random_uuid(),

  product_id text not null,

  admin_id text,
  admin_email text,

  action text not null,

  old_value jsonb,
  new_value jsonb,

  notes text,

  created_at timestamptz default now()
);

create index if not exists idx_product_audit_logs_product
on product_audit_logs(product_id);

create index if not exists idx_product_audit_logs_created
on product_audit_logs(created_at desc);
