-- View-only logins, for a screen on the wall. They can read shared things and change nothing.
create table public.viewers (user_id uuid primary key references auth.users(id) on delete cascade);
alter table public.viewers enable row level security;
revoke all on public.viewers from anon, authenticated;
grant select on public.viewers to authenticated;
create policy "own row" on public.viewers for select to authenticated using (user_id = (select auth.uid()));
create policy "wall" on public.events for select to authenticated using (owner is null and exists (select 1 from public.viewers v where v.user_id = (select auth.uid())));
create policy "wall" on public.projects for select to authenticated using (owner is null and exists (select 1 from public.viewers v where v.user_id = (select auth.uid())));
create policy "wall" on public.todos for select to authenticated using (owner is null and exists (select 1 from public.viewers v where v.user_id = (select auth.uid())));
create policy "wall" on public.settings for select to authenticated using (id = 'people' and exists (select 1 from public.viewers v where v.user_id = (select auth.uid())));
