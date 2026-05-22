-- ==============================================================
-- 0️⃣ Extensiones (solo la primera vez)
-- ==============================================================
-- Genera UUID aleatorios. Supabase incluye pgcrypto por defecto,
-- pero por si acaso lo activamos explícitamente.
create extension if not exists "pgcrypto";

-- ==============================================================
-- 1️⃣ Tabla de perfiles de usuario (extensión de auth.users)
-- ==============================================================

create table if not exists profiles (
  id         uuid primary key default auth.uid(),
  full_name  text not null,
  role       text not null check (role in ('admin','operator','viewer')),
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now()
);

alter table profiles
  add constraint fk_profiles_auth
  foreign key (id) references auth.users (id)
  on delete cascade;

-- ==============================================================
-- 2️⃣ Tabla de lotes (batches)
-- ==============================================================

create table if not exists batches (
  id               uuid primary key default gen_random_uuid(),
  product          text not null,
  status           text not null default 'created'
                     check (status in ('created','in_progress','completed','canceled')),
  current_station  text,
  created_at       timestamp with time zone default now(),
  updated_at       timestamp with time zone default now()
);

-- ==============================================================
-- 3️⃣ Tabla de unidades (windows) vinculadas a un lote
-- ==============================================================

create table if not exists windows (
  id            uuid primary key default gen_random_uuid(),
  batch_id      uuid not null,
  serial_number text not null,
  status        text not null default 'pending'
                    check (status in ('pending','scanned','finished')),
  created_at    timestamp with time zone default now(),
  updated_at    timestamp with time zone default now(),

  constraint fk_windows_batches
    foreign key (batch_id) references batches (id)
    on delete cascade
);

-- ==============================================================
-- 4️⃣ Tabla de estaciones del proceso (stations)
-- ==============================================================

create table if not exists stations (
  name        text primary key,
  description text,
  sequence    int not null unique
);

-- Inserción de estaciones de ejemplo (ON CONFLICT una sola vez)
insert into stations (name, description, sequence)
values
  ('Cutting',    'Corte del vidrio',                 1),
  ('Polishing',  'Pulido',                           2),
  ('Coating',    'Aplicación de recubrimiento',      3),
  ('Inspection', 'Inspección final',                 4)
on conflict (name) do nothing;

-- ==============================================================
-- 5️⃣ Tabla de escaneos QR (scans)
-- ==============================================================

create table if not exists scans (
  id           uuid primary key default gen_random_uuid(),
  window_id    uuid not null,
  station      text not null,
  operator_id  uuid not null,                     -- referencia a auth.users.id
  scanned_at   timestamp with time zone default now(),

  constraint fk_scans_window
    foreign key (window_id) references windows (id)
    on delete cascade,

  constraint fk_scans_station
    foreign key (station) references stations (name)
    on delete restrict,

  constraint fk_scans_operator
    foreign key (operator_id) references auth.users (id)
    on delete set null
);

-- ==============================================================
-- 6️⃣ Índices de ayuda (opcionales)
-- ==============================================================

create index if not exists idx_batches_status       on batches (status);
create index if not exists idx_windows_batch_id    on windows (batch_id);
create index if not exists idx_scans_window_id     on scans (window_id);
create index if not exists idx_scans_operator_id   on scans (operator_id);

-- ==============================================================
-- 7️⃣ Row‑Level Security (RLS) y políticas
-- ==============================================================

-- Activar RLS en las tablas de la aplicación
alter table batches   enable row level security;
alter table windows   enable row level security;
alter table scans     enable row level security;
alter table stations  enable row level security;

-- -----------------------
-- ADMIN – acceso total
-- -----------------------
create policy "admin full access" on batches
  for all
  using    (auth.jwt() ->> 'role' = 'admin')
  with check (auth.jwt() ->> 'role' = 'admin');

create policy "admin full access" on windows
  for all
  using    (auth.jwt() ->> 'role' = 'admin')
  with check (auth.jwt() ->> 'role' = 'admin');

create policy "admin full access" on scans
  for all
  using    (auth.jwt() ->> 'role' = 'admin')
  with check (auth.jwt() ->> 'role' = 'admin');

create policy "admin full access" on stations
  for all
  using    (auth.jwt() ->> 'role' = 'admin')
  with check (auth.jwt() ->> 'role' = 'admin');

-- -----------------------
-- OPERADORES
-- -----------------------

/* 1️⃣ Lectura de escaneos – solo sus propios registros */
create policy "operator select own scans" on scans
  for select
  using (auth.jwt() ->> 'role' = 'operator'
         AND operator_id = auth.uid());

/* 2️⃣ Inserción de escaneos – solo pueden crear registros para sí mismos */
create policy "operator insert scans" on scans
  for insert
  with check (auth.jwt() ->> 'role' = 'operator'
               AND operator_id = auth.uid());

/* 3️⃣ Lectura de lotes y ventanas (solo lectura) */
create policy "operator read batches" on batches
  for select
  using (auth.jwt() ->> 'role' = 'operator');

create policy "operator read windows" on windows
  for select
  using (auth.jwt() ->> 'role' = 'operator');

/* 4️⃣ Lectura de estaciones (solo lectura) */
create policy "operator read stations" on stations
  for select
  using (auth.jwt() ->> 'role' = 'operator');