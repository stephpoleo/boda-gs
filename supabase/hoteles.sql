-- Comparador de hoteles en el presupuesto. Corre este archivo una vez en Supabase → SQL Editor → Run.
-- Se puede volver a correr sin problema.

create table if not exists public.hotels (
  id         uuid primary key default gen_random_uuid(),
  name       text not null check (char_length(name) between 1 and 120),
  status     text not null default 'opcion' check (status in ('opcion', 'elegido', 'descartado')),
  data       jsonb not null default '{}'::jsonb,   -- paquete, habitaciones, requisitos, cargos, políticas, pros y contras
  created_at timestamptz not null default now()
);

alter table public.hotels enable row level security;

drop policy if exists "novios comparan hoteles" on public.hotels;
create policy "novios comparan hoteles" on public.hotels
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

grant select, insert, update, delete on public.hotels to authenticated;

notify pgrst, 'reload schema';
