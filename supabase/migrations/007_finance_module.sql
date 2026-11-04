-- ──────────────────────────────────────────────────────────────
-- Slay · Módulo de Finanzas
-- Tablas remotas, RLS por usuario y triggers de updated_at.
--
-- Las PK son compuestas (id, user_id) para que los ids fijos de las
-- categorías/cuentas sembradas puedan repetirse entre usuarios.
-- ──────────────────────────────────────────────────────────────

create extension if not exists "pgcrypto";

create table if not exists public.finance_accounts (
  id              uuid not null,
  user_id         uuid not null references public.profiles(id) on delete cascade,
  name            text not null,
  type            text not null check (type in ('cash', 'account', 'card')),
  initial_balance numeric(14, 2) not null default 0,
  current_balance numeric(14, 2) not null default 0,
  is_hidden       boolean not null default false,
  sort_order      int not null default 0,
  updated_at      timestamptz not null default now(),
  created_at      timestamptz not null default now(),
  primary key (id, user_id)
);

create table if not exists public.finance_categories (
  id          uuid not null,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  name        text not null,
  type        text not null check (type in ('income', 'expense')),
  icon        text,
  color       text,
  sort_order  int not null default 0,
  updated_at  timestamptz not null default now(),
  created_at  timestamptz not null default now(),
  primary key (id, user_id)
);

create table if not exists public.finance_transactions (
  id            uuid not null,
  user_id       uuid not null references public.profiles(id) on delete cascade,
  type          text not null check (type in ('income', 'expense', 'transfer')),
  amount        numeric(14, 2) not null,
  fee           numeric(14, 2) not null default 0,
  category_id   uuid,
  account_id    uuid not null,
  to_account_id uuid,
  date          timestamptz not null,
  note          text,
  description   text,
  tag           text,
  image_path    text,
  is_favorite   boolean not null default false,
  updated_at    timestamptz not null default now(),
  created_at    timestamptz not null default now(),
  primary key (id, user_id),
  constraint finance_transactions_account_fk
    foreign key (account_id, user_id)
    references public.finance_accounts(id, user_id)
    on delete restrict,
  constraint finance_transactions_to_account_fk
    foreign key (to_account_id, user_id)
    references public.finance_accounts(id, user_id)
    on delete restrict,
  constraint finance_transactions_category_fk
    foreign key (category_id, user_id)
    references public.finance_categories(id, user_id)
    on delete restrict
);

create index if not exists finance_accounts_user_idx
  on public.finance_accounts(user_id, sort_order);
create index if not exists finance_categories_user_idx
  on public.finance_categories(user_id, type, sort_order);
create index if not exists finance_transactions_user_date_idx
  on public.finance_transactions(user_id, date desc);
create index if not exists finance_transactions_account_idx
  on public.finance_transactions(user_id, account_id);
create index if not exists finance_transactions_category_idx
  on public.finance_transactions(user_id, category_id);

-- ── user_id automático en inserts ─────────────────────────────
create or replace function public.set_finance_user_id()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  if new.user_id is null then
    new.user_id := auth.uid();
  end if;
  if new.user_id is null then
    raise exception 'No hay sesión activa: no se puede inferir user_id';
  end if;
  return new;
end;
$$;

drop trigger if exists finance_accounts_set_user on public.finance_accounts;
create trigger finance_accounts_set_user
  before insert on public.finance_accounts
  for each row execute function public.set_finance_user_id();

drop trigger if exists finance_categories_set_user on public.finance_categories;
create trigger finance_categories_set_user
  before insert on public.finance_categories
  for each row execute function public.set_finance_user_id();

drop trigger if exists finance_transactions_set_user on public.finance_transactions;
create trigger finance_transactions_set_user
  before insert on public.finance_transactions
  for each row execute function public.set_finance_user_id();

-- ── updated_at automático ─────────────────────────────────────
create or replace function public.set_finance_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists finance_accounts_updated_at on public.finance_accounts;
create trigger finance_accounts_updated_at
  before update on public.finance_accounts
  for each row execute function public.set_finance_updated_at();

drop trigger if exists finance_categories_updated_at on public.finance_categories;
create trigger finance_categories_updated_at
  before update on public.finance_categories
  for each row execute function public.set_finance_updated_at();

drop trigger if exists finance_transactions_updated_at on public.finance_transactions;
create trigger finance_transactions_updated_at
  before update on public.finance_transactions
  for each row execute function public.set_finance_updated_at();

-- ── RLS ───────────────────────────────────────────────────────
alter table public.finance_accounts enable row level security;
alter table public.finance_categories enable row level security;
alter table public.finance_transactions enable row level security;

drop policy if exists "Users manage their own finance accounts"
  on public.finance_accounts;
create policy "Users manage their own finance accounts"
  on public.finance_accounts for all
  using (user_id = public.current_user_id())
  with check (user_id = public.current_user_id());

drop policy if exists "Users manage their own finance categories"
  on public.finance_categories;
create policy "Users manage their own finance categories"
  on public.finance_categories for all
  using (user_id = public.current_user_id())
  with check (user_id = public.current_user_id());

drop policy if exists "Users manage their own finance transactions"
  on public.finance_transactions;
create policy "Users manage their own finance transactions"
  on public.finance_transactions for all
  using (user_id = public.current_user_id())
  with check (user_id = public.current_user_id());

-- Realtime: la app hace pull explícito, pero dejamos las tablas en la
-- publicación para futuras suscripciones sin re-ejecutar la migración.
do $$
begin
  begin
    alter publication supabase_realtime add table public.finance_accounts;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.finance_categories;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.finance_transactions;
  exception when duplicate_object then null;
  end;
end;
$$;
