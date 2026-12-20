-- かぞくの窓：家族の歩数テーブル
-- Supabase SQL Editorでこのファイル全体を実行してください。

create table if not exists public.step_records (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  record_date date not null,
  steps integer not null check (steps >= 0 and steps <= 100000),
  goal_steps integer not null check (goal_steps >= 1 and goal_steps <= 100000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint step_records_user_date_unique unique (user_id, record_date)
);

alter table public.step_records enable row level security;

drop policy if exists "Family members can read step records" on public.step_records;
create policy "Family members can read step records"
on public.step_records for select to authenticated
using (
  exists (
    select 1 from public.members m
    where m.family_id = step_records.family_id
      and m.user_id = auth.uid()
  )
);

drop policy if exists "Users can insert their own step records" on public.step_records;
create policy "Users can insert their own step records"
on public.step_records for insert to authenticated
with check (
  user_id = auth.uid()
  and exists (
    select 1 from public.members m
    where m.family_id = step_records.family_id
      and m.user_id = auth.uid()
  )
);

drop policy if exists "Users can update their own step records" on public.step_records;
create policy "Users can update their own step records"
on public.step_records for update to authenticated
using (
  user_id = auth.uid()
  and exists (
    select 1 from public.members m
    where m.family_id = step_records.family_id
      and m.user_id = auth.uid()
  )
)
with check (
  user_id = auth.uid()
  and exists (
    select 1 from public.members m
    where m.family_id = step_records.family_id
      and m.user_id = auth.uid()
  )
);

grant select, insert, update on public.step_records to authenticated;

-- 家族の歩数をリアルタイム反映するために登録（未登録の場合だけ）
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'step_records'
  ) then
    alter publication supabase_realtime add table public.step_records;
  end if;
end $$;
