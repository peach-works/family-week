-- Only people listed in public.members can read or change anything.
create table public.members (user_id uuid primary key references auth.users(id) on delete cascade);
-- owner empty = shared with the family; owner set = only that person can see it.
create table public.events (id text primary key check (length(id) < 80), owner uuid references auth.users(id) on delete cascade, data jsonb not null check (length(data::text) < 20000));
create table public.settings (id text primary key check (length(id) < 80), data jsonb not null check (length(data::text) < 20000));
alter table public.members enable row level security;
alter table public.events enable row level security;
alter table public.settings enable row level security;
revoke all on public.members, public.events, public.settings from anon;
revoke all on public.members, public.events, public.settings from authenticated;
grant select on public.members to authenticated;
grant select, insert, update, delete on public.events, public.settings to authenticated;
create policy "own row" on public.members for select to authenticated using (user_id = (select auth.uid()));
create policy "family" on public.events for all to authenticated
  using ((owner is null or owner = (select auth.uid())) and exists (select 1 from public.members m where m.user_id = (select auth.uid())))
  with check ((owner is null or owner = (select auth.uid())) and exists (select 1 from public.members m where m.user_id = (select auth.uid())));
create policy "family" on public.settings for all to authenticated
  using (exists (select 1 from public.members m where m.user_id = (select auth.uid())))
  with check (exists (select 1 from public.members m where m.user_id = (select auth.uid())));
alter publication supabase_realtime add table public.events, public.settings;
