-- Gastos entre dos amigos, aislados de los grupos.
-- Cada par de amigos tiene un "grupo directo" oculto (no aparece en Grupos).
-- Así gastos, saldos y pagos reutilizan todo lo que ya existe.

alter table public.groups
  add column if not exists direct_key text unique;

comment on column public.groups.direct_key is
  'Para grupos directos entre dos amigos: "<uuid menor>:<uuid mayor>". Null en grupos normales.';

-- Devuelve el grupo directo con [friend] (lo crea si no existe).
create or replace function public.get_or_create_direct_group(friend uuid)
returns uuid
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  me uuid := auth.uid();
  k text;
  gid uuid;
begin
  if me is null then
    raise exception 'not_authenticated';
  end if;
  if friend is null or friend = me then
    raise exception 'invalid_friend';
  end if;
  if not exists (
    select 1 from public.friendships f
    where f.status = 'accepted'
      and ((f.requester = me and f.addressee = friend)
        or (f.requester = friend and f.addressee = me))
  ) then
    raise exception 'not_friends';
  end if;

  k := least(me::text, friend::text) || ':' || greatest(me::text, friend::text);

  select id into gid from public.groups where direct_key = k;

  if gid is null then
    -- El trigger pone created_by = auth.uid() y te agrega como miembro.
    insert into public.groups (name, direct_key)
    values ('Gastos entre amigos', k)
    on conflict (direct_key) do nothing
    returning id into gid;

    if gid is null then
      select id into gid from public.groups where direct_key = k;
    end if;
  end if;

  -- Por las dudas (p. ej. si alguno se fue), que estén los dos.
  insert into public.group_members (group_id, user_id, role)
  values (gid, me, 'owner'), (gid, friend, 'owner')
  on conflict (group_id, user_id) do nothing;

  -- Si estaba archivado, se desarchiva.
  update public.groups set archived_at = null
   where id = gid and archived_at is not null;

  return gid;
end;
$$;

grant execute on function public.get_or_create_direct_group(uuid) to authenticated;
