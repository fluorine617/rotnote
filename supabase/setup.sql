-- ROTNOTE cloud sync: one private JSON document per authenticated user.
create table if not exists public.rotnote_user_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create or replace function public.rotnote_set_updated_at()
returns trigger
language plpgsql
as $$ begin new.updated_at = now(); return new; end; $$;

drop trigger if exists rotnote_user_data_updated_at on public.rotnote_user_data;
create trigger rotnote_user_data_updated_at
before update on public.rotnote_user_data
for each row execute function public.rotnote_set_updated_at();

alter table public.rotnote_user_data enable row level security;
revoke all on table public.rotnote_user_data from anon, authenticated;
grant usage on schema public to authenticated;
grant select, insert, update on table public.rotnote_user_data to authenticated;

drop policy if exists "Users read their ROTNOTE data" on public.rotnote_user_data;
create policy "Users read their ROTNOTE data" on public.rotnote_user_data
  for select to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "Users create their ROTNOTE data" on public.rotnote_user_data;
create policy "Users create their ROTNOTE data" on public.rotnote_user_data
  for insert to authenticated with check ((select auth.uid()) = user_id);

drop policy if exists "Users update their ROTNOTE data" on public.rotnote_user_data;
create policy "Users update their ROTNOTE data" on public.rotnote_user_data
  for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
