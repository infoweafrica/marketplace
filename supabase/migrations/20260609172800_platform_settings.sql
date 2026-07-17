create table if not exists platform_settings (
  key text primary key,
  value jsonb not null,
  category text default 'general',
  description text,
  updated_by text,
  updated_at timestamptz default now()
);

create table if not exists platform_settings_audit_logs (
  id uuid primary key default gen_random_uuid(),
  setting_key text not null,
  old_value jsonb,
  new_value jsonb,
  admin_id text,
  action text default 'updated',
  created_at timestamptz default now()
);
