-- Invitación Stephanie & Gerardo · esquema de Supabase
-- Pega todo este archivo en Supabase → SQL Editor → Run.
-- Se puede volver a correr sin perder datos.

-- ---------- Tablas ----------
create table if not exists public.admins (
  email text primary key
);

create table if not exists public.guests (
  id              text primary key check (id ~ '^[a-z0-9]{4,32}$'),
  name            text not null check (char_length(name) between 1 and 80),
  companions      int  not null default 0 check (companions between 0 and 11),
  companion_names text not null default '' check (char_length(companion_names) <= 200),
  origin          text not null default 'CASA' check (char_length(origin) <= 4),
  side            text not null default '' check (side in ('', 'novio', 'novia')),
  tentative       boolean not null default false,
  phone           text not null default '' check (char_length(phone) <= 30),
  created_at      timestamptz not null default now()
);

-- Para bases creadas antes de que existiera la columna "side" (de parte de quién es el invitado).
alter table public.guests add column if not exists side text not null default ''
  check (side in ('', 'novio', 'novia'));

-- Invitados tentativos (todavía no es seguro invitarlos).
alter table public.guests add column if not exists tentative boolean not null default false;

-- ---------- Presupuesto y mesas ----------
-- Ayuda con el pasaje que ustedes le dan al invitado (US$).
alter table public.guests add column if not exists travel_help numeric not null default 0;

create table if not exists public.seating_tables (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  seats      int  not null default 10 check (seats between 1 and 40),
  created_at timestamptz not null default now()
);
-- Mesa de cada invitación (al borrar la mesa, la invitación queda sin mesa).
alter table public.guests add column if not exists table_id uuid references public.seating_tables(id) on delete set null;

-- Opciones de proveedores (US$). per_person: el precio se multiplica por las personas.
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

create table if not exists public.rsvps (
  guest_id   text primary key references public.guests(id) on delete cascade,
  attending  boolean not null,
  count      int not null default 0,
  companions jsonb not null default '[]'::jsonb,
  diet       text not null default '',
  lodging    text not null default '',
  message    text not null default '',
  updated_at timestamptz not null default now()
);

create table if not exists public.config (
  id   int primary key default 1 check (id = 1),
  data jsonb not null default '{}'::jsonb
);
insert into public.config (id, data) values (1, '{}'::jsonb) on conflict (id) do nothing;

-- ---------- ¿Quién es admin? ----------
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.admins
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;

-- ---------- Seguridad por filas ----------
alter table public.admins enable row level security;   -- sin políticas: nadie la lee desde la web
alter table public.guests enable row level security;
alter table public.rsvps  enable row level security;
alter table public.config enable row level security;

drop policy if exists "novios administran invitados" on public.guests;
create policy "novios administran invitados" on public.guests
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "novios administran respuestas" on public.rsvps;
create policy "novios administran respuestas" on public.rsvps
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "novios editan ajustes" on public.config;
create policy "novios editan ajustes" on public.config
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

alter table public.seating_tables enable row level security;
alter table public.vendors        enable row level security;

drop policy if exists "novios administran mesas" on public.seating_tables;
create policy "novios administran mesas" on public.seating_tables
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "novios administran presupuesto" on public.vendors;
create policy "novios administran presupuesto" on public.vendors
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

grant select, insert, update, delete on public.seating_tables, public.vendors to authenticated;

drop policy if exists "todos leen ajustes" on public.config;
create policy "todos leen ajustes" on public.config
  for select to anon, authenticated using (true);

-- ---------- Lo que puede hacer un invitado (solo con su código) ----------
create or replace function public.get_invitation(p_code text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'guest', jsonb_build_object(
      'id', g.id, 'name', g.name, 'companions', g.companions,
      'companion_names', g.companion_names, 'origin', g.origin, 'created_at', g.created_at),
    'rsvp', (select to_jsonb(r) - 'guest_id' from public.rsvps r where r.guest_id = g.id)
  )
  from public.guests g
  where g.id = lower(p_code);
$$;

create or replace function public.submit_rsvp(
  p_code text,
  p_attending boolean,
  p_companions jsonb default '[]'::jsonb,
  p_diet text default '',
  p_lodging text default '',
  p_message text default ''
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  g public.guests;
  v_comp jsonb := '[]'::jsonb;
  v_count int := 0;
  v_att boolean;
  i int;
begin
  select * into g from public.guests where id = lower(p_code);
  if not found then
    raise exception 'invitation_not_found';
  end if;

  if p_lodging is null or p_lodging not in ('', 'hotel', 'otro', 'nose') then
    p_lodging := '';
  end if;
  if p_companions is null or jsonb_typeof(p_companions) <> 'array' then
    p_companions := '[]'::jsonb;
  end if;

  -- El número de acompañantes lo deciden los novios: solo se aceptan los que tiene la invitación.
  for i in 0 .. g.companions - 1 loop
    v_att := coalesce(p_companions -> i ->> 'attending', 'true') in ('true', 't');
    v_comp := v_comp || jsonb_build_array(jsonb_build_object(
      'name', left(coalesce(p_companions -> i ->> 'name', ''), 80),
      'attending', p_attending and v_att));
  end loop;

  if p_attending then
    select 1 + count(*) into v_count
    from jsonb_array_elements(v_comp) e
    where (e ->> 'attending')::boolean;
  end if;

  insert into public.rsvps (guest_id, attending, count, companions, diet, lodging, message, updated_at)
  values (g.id, p_attending, v_count, v_comp,
          left(coalesce(p_diet, ''), 300),
          case when p_attending then p_lodging else '' end,
          left(coalesce(p_message, ''), 1000),
          now())
  on conflict (guest_id) do update set
    attending = excluded.attending, count = excluded.count, companions = excluded.companions,
    diet = excluded.diet, lodging = excluded.lodging, message = excluded.message, updated_at = now();

  return jsonb_build_object('count', v_count);
end;
$$;

revoke all on function public.get_invitation(text) from public;
revoke all on function public.submit_rsvp(text, boolean, jsonb, text, text, text) from public;
grant execute on function public.get_invitation(text) to anon, authenticated;
grant execute on function public.submit_rsvp(text, boolean, jsonb, text, text, text) to anon, authenticated;
grant execute on function public.is_admin() to anon, authenticated;

-- ---------- Después de crear sus usuarios en Authentication → Users ----------
-- Cambia los correos y corre estas líneas:
-- insert into public.admins (email) values ('correo-de-steph@ejemplo.com'), ('correo-de-gerardo@ejemplo.com')
--   on conflict do nothing;

-- ---------- Croquis de mesas y acomodo por persona ----------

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

-- ---------- Comparador de hoteles ----------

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
