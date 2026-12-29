-- Todos los miembros de un grupo son admin (app entre amigos).
-- Antes solo el "owner" podía agregar/sacar miembros y solo el creador
-- podía borrar el grupo.

-- 1) "Owner" pasa a ser cualquier miembro. Esto abre add_group_member y las
--    políticas de insert/update/delete de group_members.
create or replace function public.is_group_owner(gid uuid, uid uuid)
returns boolean
language sql
stable
set search_path to 'public'
as $$
  select public.is_group_member(gid, uid);
$$;

-- 2) Cualquier miembro puede borrar el grupo.
drop policy if exists groups_delete_creator on public.groups;
drop policy if exists groups_delete_members on public.groups;
create policy groups_delete_members on public.groups
  for delete using (public.is_group_member(id, auth.uid()));

-- 3) Cualquier miembro puede editar el grupo (nombre, etc.).
drop policy if exists groups_update_members on public.groups;
create policy groups_update_members on public.groups
  for update using (public.is_group_member(id, auth.uid()))
  with check (public.is_group_member(id, auth.uid()));
