-- Πακέτα επισκέψεων (π.χ. 8 επισκέψεις = 100 €, πληρωμή μία φορά).
-- Τρέξε το μία φορά στο Supabase: SQL Editor > New query > Run.
-- Προϋπόθεση: έχεις ήδη τρέξει το admin-billing.sql.

alter table public.billing_plans add column if not exists pkg_visits int;

-- Επιτρέπει και την τιμή 'package' στο πεδίο mode.
do $$
declare c record;
begin
  for c in
    select conname from pg_constraint
    where conrelid = 'public.billing_plans'::regclass and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%mode%'
  loop
    execute format('alter table public.billing_plans drop constraint %I', c.conname);
  end loop;
end $$;
alter table public.billing_plans
  add constraint billing_plans_mode_check check (mode in ('monthly','visit','package'));

create table if not exists public.package_payments (
  patient_key text not null,
  cat         text not null,
  pkg_no      int  not null,
  amount_due  numeric,
  amount      numeric default 0,
  paid_at     date,
  method      text,
  receipt     boolean default false,
  updated_at  timestamptz default now(),
  primary key (patient_key, cat, pkg_no)
);
alter table public.package_payments enable row level security;
drop policy if exists "Admin manages package_payments" on public.package_payments;
create policy "Admin manages package_payments" on public.package_payments
  for all to authenticated using (true) with check (true);
