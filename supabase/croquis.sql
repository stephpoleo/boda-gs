-- Croquis de mesas: posición de cada mesa y elemento en el salón, y acomodo persona por persona.
-- Corre este archivo una vez en Supabase → SQL Editor → Run (después de presupuesto-y-mesas.sql).
-- Se puede volver a correr sin problema.

-- Posición y forma de cada mesa o elemento (en metros, desde la esquina superior izquierda del salón).
alter table public.seating_tables add column if not exists kind  text    not null default 'mesa';     -- mesa, pista, barra, dj, pastel, entrada
alter table public.seating_tables add column if not exists shape text    not null default 'redonda';  -- redonda, rect, novios
alter table public.seating_tables add column if not exists x     numeric;                              -- vacío = todavía sin colocar
alter table public.seating_tables add column if not exists y     numeric;
alter table public.seating_tables add column if not exists rot   int     not null default 0;
alter table public.seating_tables add column if not exists w     numeric;                              -- ancho y largo de pista, barra, etc.
alter table public.seating_tables add column if not exists h     numeric;

-- La pista, la barra y demás no tienen lugares.
alter table public.seating_tables drop constraint if exists seating_tables_seats_check;
alter table public.seating_tables add constraint seating_tables_seats_check check (seats between 0 and 40);

-- Cada invitación se sienta en la mesa de guests.table_id. Si alguien de esa invitación
-- va en otra mesa (o sin mesa), aquí queda la excepción. person_id = "<código>:<n>", n = 0 es el invitado principal.
create table if not exists public.seat_overrides (
  person_id  text primary key check (person_id ~ '^[a-z0-9]{4,32}:[0-9]{1,2}$'),
  guest_id   text not null references public.guests(id) on delete cascade,
  table_id   uuid references public.seating_tables(id) on delete set null,
  updated_at timestamptz not null default now()
);

alter table public.seat_overrides enable row level security;

drop policy if exists "novios acomodan personas" on public.seat_overrides;
create policy "novios acomodan personas" on public.seat_overrides
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

grant select, insert, update, delete on public.seat_overrides to authenticated;

notify pgrst, 'reload schema';
