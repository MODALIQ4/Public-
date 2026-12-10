create table if not exists public.study_progress (
 user_id uuid primary key references auth.users(id) on delete cascade,
 snapshot jsonb not null default '{}'::jsonb,
 updated_at timestamptz not null default now()
);
create table if not exists public.memberships (
 user_id uuid primary key references auth.users(id) on delete cascade,
 tier text not null default 'free' check (tier in ('free','premium'))
);
alter table public.study_progress enable row level security;
alter table public.memberships enable row level security;
revoke all on public.study_progress, public.memberships from anon, authenticated;
grant select, insert, update on public.study_progress to authenticated;
grant select on public.memberships to authenticated;
drop policy if exists "Read own progress" on public.study_progress;
create policy "Read own progress" on public.study_progress for select to authenticated using (auth.uid() = user_id);
drop policy if exists "Insert own progress" on public.study_progress;
create policy "Insert own progress" on public.study_progress for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Update own progress" on public.study_progress;
create policy "Update own progress" on public.study_progress for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "Read own membership" on public.memberships;
create policy "Read own membership" on public.memberships for select to authenticated using (auth.uid() = user_id);
