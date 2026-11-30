-- Presupuesto, ayuda con pasajes y mesas. Se puede correr más de una vez sin problema.

alter table public.guests add column if not exists travel_help numeric not null default 0;

create table if not exists public.seating_tables (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  seats      int  not null default 10 check (seats between 1 and 40),
  created_at timestamptz not null default now()
);
alter table public.guests add column if not exists table_id uuid references public.seating_tables(id) on delete set null;

create table if not exists public.vendors (
  id         uuid primary key default gen_random_uuid(),
  category   text not null,
  name       text not null,
  price      numeric not null default 0,
  per_person boolean not null default false,
  status     text not null default 'opcion' check (status in ('opcion', 'elegido', 'descartado')),
  contact    text not null default '',
  notes      text not null default '',
  created_at timestamptz not null default now()
);

alter table public.seating_tables enable row level security;
alter table public.vendors        enable row level security;

drop policy if exists "novios administran mesas" on public.seating_tables;
create policy "novios administran mesas" on public.seating_tables
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "novios administran presupuesto" on public.vendors;
create policy "novios administran presupuesto" on public.vendors
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Los proyectos nuevos de Supabase ya no dan acceso automático a tablas nuevas.
grant select, insert, update, delete on public.seating_tables, public.vendors to authenticated;

-- Que la API vea las tablas nuevas de inmediato.
notify pgrst, 'reload schema';
