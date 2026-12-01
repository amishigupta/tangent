-- Tangent: database setup
-- Run this once in the Supabase dashboard: SQL Editor, New query, paste, Run.
-- It creates the three tables, the private "audio" storage bucket,
-- and Row Level Security rules so each user only ever sees their own data.

-- ============================================================
-- 1. ideas: one row per ongoing idea (e.g. "Porch Light")
-- ============================================================
create table public.ideas (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title         text not null default '',
  mode          text not null default 'general'
                check (mode in ('songwriter', 'writer', 'designer', 'founder', 'general')),
  summary       text not null default '',
  notes         jsonb not null default '[]',   -- list of { heading, items }
  map_markdown  text not null default '',      -- the mind map outline
  map_links     jsonb not null default '[]',   -- dashed links: list of { from, to, type }
  draft         text not null default '',
  next_prompts  jsonb not null default '[]',   -- the three "Record next" questions
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- ============================================================
-- 2. memos: one row per recording that reached the server
-- ============================================================
create table public.memos (
  id                uuid primary key,          -- the app sends the same id it uses on the phone
  user_id           uuid not null default auth.uid() references auth.users (id) on delete cascade,
  idea_id           uuid references public.ideas (id) on delete set null,  -- empty until routed
  transcript        text,
  audio_path        text not null,             -- e.g. "<user id>/<memo id>.m4a" in the audio bucket
  duration_seconds  double precision not null default 0,
  status            text not null default 'uploaded'
                    check (status in ('uploaded', 'transcribed', 'routed', 'rebuilt', 'failed')),
  route_confidence  real,
  route_reason      text,
  source            text not null default 'original'
                    check (source in ('original', 'question', 'idea_map')),
  prompt            text,                      -- the Thinking partner question it answers, if any
  created_at        timestamptz not null default now()
);

create index memos_user_created on public.memos (user_id, created_at);
create index memos_idea on public.memos (idea_id);

-- ============================================================
-- 3. insights: what the thinking partner noticed about an idea
-- ============================================================
create table public.insights (
  id            uuid primary key default gen_random_uuid(),
  idea_id       uuid not null references public.ideas (id) on delete cascade,
  type          text not null
                check (type in ('contradiction', 'circling', 'open_question', 'gap', 'connection')),
  text          text not null,
  memo_numbers  int[] not null default '{}',
  created_at    timestamptz not null default now()
);

create index insights_idea on public.insights (idea_id);

-- ============================================================
-- 4. Row Level Security: each user only sees their own rows
-- ============================================================
-- Once RLS is on, a table returns nothing unless a policy below allows it.
-- auth.uid() is the id of the user making the request.

alter table public.ideas    enable row level security;
alter table public.memos    enable row level security;
alter table public.insights enable row level security;

create policy "Users manage their own ideas"
  on public.ideas for all
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users manage their own memos"
  on public.memos for all
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Insights don't have their own user_id: they belong to whoever owns the idea.
create policy "Users manage insights on their own ideas"
  on public.insights for all
  to authenticated
  using (exists (
    select 1 from public.ideas
    where ideas.id = insights.idea_id and ideas.user_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from public.ideas
    where ideas.id = insights.idea_id and ideas.user_id = (select auth.uid())
  ));

-- ============================================================
-- 5. Storage: a private "audio" bucket, one folder per user
-- ============================================================
insert into storage.buckets (id, name, public)
values ('audio', 'audio', false)
on conflict (id) do nothing;

-- Files live at "<user id>/<memo id>.m4a". The first folder in the path must be your own user id.
create policy "Users read their own audio"
  on storage.objects for select
  to authenticated
  using (bucket_id = 'audio' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Users upload their own audio"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'audio' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Users update their own audio"
  on storage.objects for update
  to authenticated
  using (bucket_id = 'audio' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Users delete their own audio"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'audio' and (storage.foldername(name))[1] = (select auth.uid())::text);
