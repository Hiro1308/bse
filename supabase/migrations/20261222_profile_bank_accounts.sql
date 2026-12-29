-- Cuentas de banco del perfil: lista de {bank, currency, number}.
-- La ven los usuarios logueados (como el resto de profiles) para poder pagarte.
alter table public.profiles
  add column if not exists bank_accounts jsonb not null default '[]'::jsonb
  check (jsonb_typeof(bank_accounts) = 'array' and jsonb_array_length(bank_accounts) <= 20);
