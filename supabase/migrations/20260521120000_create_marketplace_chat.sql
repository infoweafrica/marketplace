create table if not exists public.chat_conversations (
  id uuid primary key default gen_random_uuid(),
  product_id text,
  product_name text,
  product_image text,
  buyer_id text not null,
  buyer_name text,
  seller_id text not null,
  seller_name text,
  participant_ids text[] not null,
  last_message text,
  buyer_unread integer not null default 0,
  seller_unread integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  chat_id uuid not null references public.chat_conversations(id) on delete cascade,
  sender_id text not null,
  sender_name text,
  message_type text not null default 'text',
  text_content text,
  image_url text,
  voice_url text,
  voice_duration_seconds integer,
  voice_transcription text,
  price_offer numeric,
  location_data jsonb,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists chat_conversations_participant_ids_idx
on public.chat_conversations using gin (participant_ids);

create index if not exists chat_messages_chat_id_created_at_idx
on public.chat_messages (chat_id, created_at);

alter table public.chat_conversations enable row level security;
alter table public.chat_messages enable row level security;

drop policy if exists "Users can read their conversations" on public.chat_conversations;
create policy "Users can read their conversations"
on public.chat_conversations
for select
using (auth.uid()::text = any(participant_ids));

drop policy if exists "Users can create conversations" on public.chat_conversations;
create policy "Users can create conversations"
on public.chat_conversations
for insert
with check (auth.uid()::text = any(participant_ids));

drop policy if exists "Users can update their conversations" on public.chat_conversations;
create policy "Users can update their conversations"
on public.chat_conversations
for update
using (auth.uid()::text = any(participant_ids));

drop policy if exists "Users can read chat messages" on public.chat_messages;
create policy "Users can read chat messages"
on public.chat_messages
for select
using (
  exists (
    select 1
    from public.chat_conversations c
    where c.id = chat_messages.chat_id
      and auth.uid()::text = any(c.participant_ids)
  )
);

drop policy if exists "Users can send chat messages" on public.chat_messages;
create policy "Users can send chat messages"
on public.chat_messages
for insert
with check (
  auth.uid()::text = sender_id
  and exists (
    select 1
    from public.chat_conversations c
    where c.id = chat_messages.chat_id
      and auth.uid()::text = any(c.participant_ids)
  )
);
