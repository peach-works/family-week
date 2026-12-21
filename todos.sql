-- Projects and to-dos. owner empty = shared; owner set = private to that person.
-- A to-do sent to the other person starts as 'pending' until they accept or decline it.
create table public.projects (id text primary key check (length(id) < 80), owner uuid references public.members(user_id) on delete cascade, data jsonb not null check (length(data::text) < 5000));
create table public.todos (id text primary key check (length(id) < 80), owner uuid references public.members(user_id) on delete cascade, project text references public.projects(id) on delete cascade, sender uuid references public.members(user_id) on delete set null, state text not null default 'open' check (state in ('open','pending','declined')), data jsonb not null check (length(data::text) < 5000), check (state = 'open' or (owner is not null and project is null)));
create index on public.todos (project);
alter table public.projects enable row level security;
alter table public.todos enable row level security;
revoke all on public.projects, public.todos from anon, authenticated;
grant select, insert, update, delete on public.projects, public.todos to authenticated;
create policy "family" on public.projects for all to authenticated
  using ((owner is null or owner = (select auth.uid())) and exists (select 1 from public.members m where m.user_id = (select auth.uid())))
  with check ((owner is null or owner = (select auth.uid())) and exists (select 1 from public.members m where m.user_id = (select auth.uid())));
create policy "see" on public.todos for select to authenticated
  using ((owner is null or owner = (select auth.uid()) or sender = (select auth.uid())) and exists (select 1 from public.members m where m.user_id = (select auth.uid())));
create policy "add" on public.todos for insert to authenticated
  with check (exists (select 1 from public.members m where m.user_id = (select auth.uid())) and (
    ((owner is null or owner = (select auth.uid())) and sender is null and state = 'open')
    or (owner <> (select auth.uid()) and sender = (select auth.uid()) and state = 'pending')));
create policy "change" on public.todos for update to authenticated
  using ((owner is null or owner = (select auth.uid())) and exists (select 1 from public.members m where m.user_id = (select auth.uid())))
  with check ((owner is null or owner = (select auth.uid())) and exists (select 1 from public.members m where m.user_id = (select auth.uid())));
create policy "remove" on public.todos for delete to authenticated
  using ((owner is null or owner = (select auth.uid()) or (sender = (select auth.uid()) and state in ('pending','declined'))) and exists (select 1 from public.members m where m.user_id = (select auth.uid())));
-- A job always has the same privacy as its project.
create function public.todo_owner() returns trigger language plpgsql set search_path = '' as $$ begin
  if new.project is not null then select p.owner into new.owner from public.projects p where p.id = new.project; if not found then raise exception 'no such project'; end if; end if; return new; end $$;
create trigger todo_owner before insert or update on public.todos for each row execute function public.todo_owner();
create function public.project_owner() returns trigger language plpgsql set search_path = '' as $$ begin
  update public.todos set owner = new.owner where project = new.id; return null; end $$;
create trigger project_owner after update of owner on public.projects for each row when (old.owner is distinct from new.owner) execute function public.project_owner();
alter publication supabase_realtime add table public.projects, public.todos;
