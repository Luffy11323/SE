-- ============================================================
-- Self Evaluator — Supabase Schema
-- Three-Engine app: Daily Check-in (E1), MCQ Journey (E2),
-- Muhasabah Pool secondary write (E3 primary is Firestore)
--
-- HOW TO USE:
-- 1. Open your Supabase project → SQL Editor
-- 2. Paste this entire file and click Run
-- 3. All tables, indexes, RLS policies, and views will be created
-- ============================================================

-- ─── Enable UUID extension (usually already enabled) ────────
create extension if not exists "uuid-ossp";

-- ============================================================
-- TABLE: users
-- Stores bot-side user records (keyed by display_name / user_id
-- passed from Flutter — typically Supabase auth UUID)
-- ============================================================
create table if not exists public.users (
  id           uuid primary key default uuid_generate_v4(),
  display_name text not null unique,        -- Flutter passes Supabase auth UUID here
  email        text,
  last_seen    timestamptz default now(),
  created_at   timestamptz default now()
);

create index if not exists idx_users_display_name on public.users(display_name);

-- ============================================================
-- TABLE: journeys
-- One row per (user_id, category) pair.
-- Stores MCQ session state and cumulative AI summaries.
-- ============================================================
create table if not exists public.journeys (
  id                 uuid primary key default uuid_generate_v4(),
  user_id            text not null,         -- matches users.display_name
  category           text not null,
  status             text default 'active', -- 'active' | 'completed'
  pending_questions  jsonb default '[]'::jsonb,   -- MCQs not yet answered
  cumulative_summary jsonb default '{}'::jsonb,   -- AI-generated running summary
  main_loopholes     jsonb default '[]'::jsonb,   -- low-score areas
  overall_avg_score  numeric(4,2) default 0,
  is_completed       boolean default false,
  journey_notes      text,
  last_active_at     timestamptz default now(),
  created_at         timestamptz default now(),
  unique(user_id, category)
);

create index if not exists idx_journeys_user    on public.journeys(user_id);
create index if not exists idx_journeys_cat     on public.journeys(category);
create index if not exists idx_journeys_user_cat on public.journeys(user_id, category);

-- ============================================================
-- TABLE: mcq_answers
-- Each row = one MCQ answer within a journey session.
-- ============================================================
create table if not exists public.mcq_answers (
  id            uuid primary key default uuid_generate_v4(),
  journey_id    uuid not null references public.journeys(id) on delete cascade,
  question_text text not null,
  answer_text   text not null,
  score         int  not null check (score between 1 and 5),
  batch_number  bigint,                     -- unix timestamp of the submission batch
  answered_at   timestamptz default now()
);

create index if not exists idx_mcq_answers_journey on public.mcq_answers(journey_id);

-- ============================================================
-- TABLE: chat_history
-- Engine 1 conversation log per user.
-- ============================================================
create table if not exists public.chat_history (
  id               uuid primary key default uuid_generate_v4(),
  user_id          text not null,
  message_type     text not null check (message_type in ('user', 'bot')),
  content          text not null,
  category_context text,
  happened_at      timestamptz default now()
);

create index if not exists idx_chat_history_user     on public.chat_history(user_id);
create index if not exists idx_chat_history_happened on public.chat_history(happened_at desc);

-- ============================================================
-- TABLE: reminders
-- Scheduled Engine 1/2 follow-up reminders.
-- ============================================================
create table if not exists public.reminders (
  id             uuid primary key default uuid_generate_v4(),
  user_id        text not null,
  journey_id     uuid references public.journeys(id) on delete set null,
  scheduled_for  timestamptz not null,
  type           text not null,              -- 'daily_check' | 'weekly_review' | 'journey_followup'
  status         text default 'pending',     -- 'pending' | 'sent' | 'cancelled'
  created_at     timestamptz default now()
);

create index if not exists idx_reminders_user      on public.reminders(user_id);
create index if not exists idx_reminders_scheduled on public.reminders(scheduled_for);
create index if not exists idx_reminders_status    on public.reminders(status);

-- ============================================================
-- TABLE: pools  (Engine 3 — secondary write from Flutter)
-- Primary Engine 3 data lives in Firestore.
-- This table is written to in parallel for future backend alignment.
-- ============================================================
create table if not exists public.pools (
  id             uuid primary key default uuid_generate_v4(),
  owner_id       text not null,             -- Supabase auth UUID
  category       text not null,
  share_token    text not null unique,
  question_ids   jsonb default '[]'::jsonb,
  min_threshold  int  default 5,
  response_count int  default 0,
  created_at     timestamptz default now()
);

create index if not exists idx_pools_owner on public.pools(owner_id);
create index if not exists idx_pools_token on public.pools(share_token);

-- ============================================================
-- VIEWS (optional but useful in Supabase dashboard)
-- ============================================================

-- User summary: last activity + journey count + chat count
create or replace view public.user_summary as
select
  u.display_name,
  u.email,
  u.last_seen,
  count(distinct j.id)  as total_journeys,
  count(distinct ch.id) as total_messages,
  max(j.last_active_at) as last_journey_at
from public.users u
left join public.journeys j     on j.user_id = u.display_name
left join public.chat_history ch on ch.user_id = u.display_name
group by u.display_name, u.email, u.last_seen;

-- Upcoming reminders
create or replace view public.upcoming_reminders as
select r.*, j.category
from public.reminders r
left join public.journeys j on j.id = r.journey_id
where r.status = 'pending'
  and r.scheduled_for > now()
order by r.scheduled_for;

-- ============================================================
-- ROW LEVEL SECURITY
-- Enable RLS on all tables.
-- The backend uses the SERVICE ROLE key (bypasses RLS).
-- Flutter uses the ANON key — these policies lock it down.
-- ============================================================

alter table public.users          enable row level security;
alter table public.journeys       enable row level security;
alter table public.mcq_answers    enable row level security;
alter table public.chat_history   enable row level security;
alter table public.reminders      enable row level security;
alter table public.pools          enable row level security;

-- Allow authenticated Flutter users to read/write their own rows only
-- (Flutter Supabase client is authenticated; user_id matches auth.uid()::text)

create policy "users: own row only" on public.users
  for all using (display_name = auth.uid()::text);

create policy "journeys: own rows only" on public.journeys
  for all using (user_id = auth.uid()::text);

create policy "mcq_answers: via journey ownership" on public.mcq_answers
  for all using (
    journey_id in (
      select id from public.journeys where user_id = auth.uid()::text
    )
  );

create policy "chat_history: own rows only" on public.chat_history
  for all using (user_id = auth.uid()::text);

create policy "reminders: own rows only" on public.reminders
  for all using (user_id = auth.uid()::text);

create policy "pools: own rows only" on public.pools
  for all using (owner_id = auth.uid()::text);

-- ============================================================
-- DONE ✅
-- Tables: users, journeys, mcq_answers, chat_history, reminders, pools
-- Views:  user_summary, upcoming_reminders
-- RLS:    enabled on all tables
-- ============================================================
