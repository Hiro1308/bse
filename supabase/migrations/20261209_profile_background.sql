-- Fondo del personaje en el perfil (null = blanco).
alter table public.profiles
  add column if not exists profile_background text
  check (profile_background is null or profile_background ~ '^[a-z_]{1,40}$');
