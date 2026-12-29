-- Deudas directas: cada uno le debe a quien pagó, y listo.
-- Antes get_group_debts armaba un plan con la menor cantidad de pagos, que
-- no coincidía con los gastos reales entre dos personas.
--
-- Por cada par: lo que A le debe a B por gastos que pagó B, menos lo que B
-- le debe a A, menos los pagos y perdones entre ellos.
create or replace function public.get_group_debts(gid uuid)
returns table(from_user uuid, to_user uuid, amount numeric)
language sql
stable
set search_path to 'public'
as $$
  with flows as (
    -- Gastos: quien participó le debe su parte a quien pagó.
    select coalesce(s.user_id, s.guest_id) as debtor,
           coalesce(e.paid_by, e.paid_by_guest) as creditor,
           s.share as amt
    from public.expenses e
    join public.expense_shares s on s.expense_id = e.id
    where e.group_id = gid
    union all
    -- Pagos y perdones: descuentan la deuda.
    select coalesce(st.to_user, st.to_guest),
           coalesce(st.from_user, st.from_guest),
           st.amount
    from public.settlements st
    where st.group_id = gid
  ),
  pairs as (
    select least(debtor, creditor) as a,
           greatest(debtor, creditor) as b,
           round(sum(case when debtor < creditor then amt else -amt end), 2) as net
    from flows
    where debtor <> creditor
    group by 1, 2
  )
  select case when net > 0 then a else b end,
         case when net > 0 then b else a end,
         abs(net)
  from pairs
  where abs(net) >= 0.01
    and public.is_group_member(gid, auth.uid())
  order by 3 desc;
$$;
