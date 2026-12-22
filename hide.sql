-- "Hide from the iPad": shared events and to-dos with data.nowall = true are kept from the wall logins.
drop policy "wall" on public.events;
create policy "wall" on public.events for select to authenticated using (owner is null and (data->'nowall') is distinct from 'true'::jsonb and exists (select 1 from public.viewers v where v.user_id = (select auth.uid())));
drop policy "wall" on public.todos;
create policy "wall" on public.todos for select to authenticated using (owner is null and (data->'nowall') is distinct from 'true'::jsonb and exists (select 1 from public.viewers v where v.user_id = (select auth.uid())));
