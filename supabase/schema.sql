-- =========================================================
-- Plataforma de Ofrendas · Base de datos en Supabase
-- Pegar completo en: Supabase > SQL Editor > New query > Run
-- =========================================================

-- 1) Ofrendas que llegan en los informes de las unidades móviles
create table if not exists public.registros (
  id          text primary key,              -- código único que genera la app del celular
  tipo        text not null check (tipo in ('efectivo','especie','gary')),
  fecha       date,
  hora        text,
  evento      text,                          -- actividad / radiomaratón
  municipio   text,
  aldea       text,
  donante     text,
  nota        text,
  usuario     text,                          -- quién registró en la unidad
  movil       text,                          -- número de unidad móvil
  monto       numeric(12,2) default 0,       -- efectivo y Grupo Gary
  mes         text,                          -- mes que cubre (Grupo Gary)
  cat         text,                          -- Animal / Grano / Otro
  articulo    text,
  cantidad    numeric(12,2) default 0,
  medida      text,
  creado      timestamptz,
  archivo     text,                          -- informe del que vino
  subido_por  uuid default auth.uid(),
  subido_en   timestamptz default now()
);
create index if not exists registros_fecha_idx on public.registros (fecha);
create index if not exists registros_movil_idx on public.registros (movil);
create index if not exists registros_municipio_idx on public.registros (municipio);

-- 2) Ventas de animales y productos en especie (en el camino o en el bazar de la radio)
create table if not exists public.ventas (
  id          text primary key default gen_random_uuid()::text,
  reg         text not null references public.registros(id) on delete cascade,
  cant        numeric(12,2) not null check (cant > 0),
  precio      numeric(12,2) not null check (precio >= 0),
  fecha       date default current_date,
  hora        text,
  comprador   text,
  usuario     text,                          -- quién vendió (si fue en la unidad móvil)
  movil       text,                          -- unidad móvil que vendió
  origen      text default 'plataforma',     -- 'app' = vendido en el camino, 'plataforma' = en la radio
  creado_por  uuid default auth.uid(),
  creado_en   timestamptz default now()
);
create index if not exists ventas_reg_idx on public.ventas (reg);

-- 3) Bitácora de informes subidos
create table if not exists public.cargas (
  archivo     text primary key,
  usuario     text,
  movil       text,
  fecha       date,
  registros   int,
  nuevos      int,
  subido      timestamptz default now(),
  subido_por  uuid default auth.uid()
);

-- 4) Seguridad: solo usuarios con sesión iniciada pueden ver y escribir
alter table public.registros enable row level security;
alter table public.ventas    enable row level security;
alter table public.cargas    enable row level security;

do $$
declare t text;
begin
  foreach t in array array['registros','ventas','cargas'] loop
    execute format('drop policy if exists "leer_%1$s" on public.%1$s', t);
    execute format('drop policy if exists "escribir_%1$s" on public.%1$s', t);
    execute format('create policy "leer_%1$s" on public.%1$s for select to authenticated using (true)', t);
    execute format('create policy "escribir_%1$s" on public.%1$s for all to authenticated using (true) with check (true)', t);
  end loop;
end $$;

-- 5) Vistas para consultar directo en Supabase (Table Editor o SQL)
create or replace view public.v_registros_con_venta
with (security_invoker = true) as
select r.*,
       coalesce(v.vendido,0)  as vendido,
       coalesce(v.ingreso,0)  as ingreso_venta,
       greatest(r.cantidad - coalesce(v.vendido,0),0) as por_vender,
       case when r.tipo = 'especie' then coalesce(v.ingreso,0) else r.monto end as valor
from public.registros r
left join (select reg, sum(cant) vendido, sum(precio) ingreso from public.ventas group by reg) v on v.reg = r.id;

create or replace view public.v_resumen_municipio
with (security_invoker = true) as
select coalesce(municipio,'(sin municipio)') as municipio,
       sum(case when tipo='efectivo' then valor else 0 end) as efectivo,
       sum(case when tipo='gary'     then valor else 0 end) as gary,
       sum(case when tipo='especie'  then valor else 0 end) as ventas_especie,
       sum(valor) as total,
       count(*)   as registros
from public.v_registros_con_venta
group by 1 order by total desc;

create or replace view public.v_resumen_unidad
with (security_invoker = true) as
select movil, usuario,
       sum(valor) as total, count(*) as registros,
       min(fecha) as desde, max(fecha) as hasta
from public.v_registros_con_venta
group by movil, usuario order by total desc;
