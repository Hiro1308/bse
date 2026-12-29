-- Archivar pasa a ser del grupo (vale para todos sus miembros), no de cada
-- miembro. La app lee groups.archived_at.
alter table public.groups
  add column if not exists archived_at timestamptz;

-- Grupos que alguien ya había archivado quedan archivados para todos.
update public.groups g
   set archived_at = gm.max_at
  from (select group_id, max(archived_at) as max_at
          from public.group_members
         where archived_at is not null
         group by group_id) gm
 where gm.group_id = g.id and g.archived_at is null;

-- Cualquier miembro puede archivar o desarchivar.
create or replace function public.set_group_archived(gid uuid, archived boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not_authenticated';
  end if;

  if not public.is_group_member(gid, me) then
    raise exception 'not_member';
  end if;

  update public.groups
     set archived_at = case when archived then now() else null end
   where id = gid;
end;
$$;
