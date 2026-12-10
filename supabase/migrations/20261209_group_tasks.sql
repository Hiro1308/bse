-- Tareas compartidas de un grupo.
-- Cualquier miembro puede crear, editar, asignar, completar y borrar.
-- assigned_to null = la tarea es para todos.

create table if not exists public.group_tasks (
  id           uuid primary key default gen_random_uuid(),
  group_id     uuid not null references public.groups(id) on delete cascade,
  text         text not null check (char_length(btrim(text)) between 1 and 200),
  assigned_to  uuid references public.profiles(id) on delete set null,
  created_by   uuid default auth.uid() references public.profiles(id) on delete set null,
  created_at   timestamptz not null default now(),
  completed_by uuid references public.profiles(id) on delete set null,
  completed_at timestamptz
);

create index if not exists group_tasks_group_idx
  on public.group_tasks (group_id, created_at);

-- Quién crea y quién completa lo decide la base, no el cliente.
create or replace function public.group_tasks_set_actors()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Cambios hechos por el sistema (dashboard, service role, cascadas al
  -- borrar un perfil) no tienen usuario: se aplican tal cual.
  if auth.uid() is null then
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.created_by := auth.uid();
    new.created_at := now();
  else
    new.created_by := old.created_by;
    new.created_at := old.created_at;
    new.group_id   := old.group_id;
  end if;

  if new.completed_at is null then
    new.completed_by := null;
  elsif tg_op = 'INSERT' or old.completed_at is null then
    -- Se acaba de marcar como completada: la completó quien hace el cambio.
    new.completed_by := auth.uid();
    new.completed_at := now();
  else
    -- Ya estaba completada: se conserva quién y cuándo.
    new.completed_by := old.completed_by;
    new.completed_at := old.completed_at;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_group_tasks_set_actors on public.group_tasks;
create trigger trg_group_tasks_set_actors
  before insert or update on public.group_tasks
  for each row execute function public.group_tasks_set_actors();

alter table public.group_tasks enable row level security;

drop policy if exists group_tasks_select_members on public.group_tasks;
create policy group_tasks_select_members on public.group_tasks
  for select to authenticated
  using (public.is_group_member(group_id, auth.uid()));

drop policy if exists group_tasks_insert_members on public.group_tasks;
create policy group_tasks_insert_members on public.group_tasks
  for insert to authenticated
  with check (
    public.is_group_member(group_id, auth.uid())
    and (assigned_to is null or public.is_group_member(group_id, assigned_to))
  );

drop policy if exists group_tasks_update_members on public.group_tasks;
create policy group_tasks_update_members on public.group_tasks
  for update to authenticated
  using (public.is_group_member(group_id, auth.uid()))
  with check (
    public.is_group_member(group_id, auth.uid())
    and (assigned_to is null or public.is_group_member(group_id, assigned_to))
  );

drop policy if exists group_tasks_delete_members on public.group_tasks;
create policy group_tasks_delete_members on public.group_tasks
  for delete to authenticated
  using (public.is_group_member(group_id, auth.uid()));
