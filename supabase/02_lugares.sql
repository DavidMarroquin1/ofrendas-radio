-- =========================================================
-- Actualización 2: catálogo de aldeas / cantones y departamento
-- Pegar en: Supabase > SQL Editor > New query > Run
-- (Se puede correr más de una vez sin problema.)
-- =========================================================

-- 1) Departamento y marca de "lugar escrito a mano" en cada ofrenda
alter table public.registros add column if not exists departamento text;
alter table public.registros add column if not exists lugar_nuevo boolean default false;
create index if not exists registros_depto_idx on public.registros (departamento);

-- 2) Catálogo de aldeas, cantones, caseríos, colonias...
create table if not exists public.lugares (
  id            bigint generated always as identity primary key,
  departamento  text not null,
  municipio     text not null,
  nombre        text not null,
  tipo          text default 'Aldea',          -- Aldea / Cantón / Caserío / Colonia / Zona / Finca / Otro
  activo        boolean default true,
  creado_en     timestamptz default now(),
  unique (departamento, municipio, nombre)
);
create index if not exists lugares_muni_idx on public.lugares (departamento, municipio);

alter table public.lugares enable row level security;
drop policy if exists "leer_lugares_publico" on public.lugares;
drop policy if exists "escribir_lugares" on public.lugares;
-- La app del celular descarga el catálogo sin iniciar sesión (solo lectura; son nombres de lugares).
create policy "leer_lugares_publico" on public.lugares for select to anon, authenticated using (true);
-- Solo usuarios de la plataforma pueden agregar, cambiar o quitar lugares.
create policy "escribir_lugares" on public.lugares for all to authenticated using (true) with check (true);

grant select on public.lugares to anon;
grant select, insert, update, delete on public.lugares to authenticated;

-- 3) Volver a crear las vistas para que incluyan el departamento
drop view if exists public.v_resumen_departamento;
drop view if exists public.v_resumen_municipio;
drop view if exists public.v_resumen_unidad;
drop view if exists public.v_registros_con_venta;

create view public.v_registros_con_venta
with (security_invoker = true) as
select r.*,
       coalesce(v.vendido,0)  as vendido,
       coalesce(v.ingreso,0)  as ingreso_venta,
       greatest(r.cantidad - coalesce(v.vendido,0),0) as por_vender,
       case when r.tipo = 'especie' then coalesce(v.ingreso,0) else r.monto end as valor
from public.registros r
left join (select reg, sum(cant) vendido, sum(precio) ingreso from public.ventas group by reg) v on v.reg = r.id;

create view public.v_resumen_municipio
with (security_invoker = true) as
select coalesce(departamento,'(sin departamento)') as departamento,
       coalesce(municipio,'(sin municipio)') as municipio,
       sum(case when tipo='efectivo' then valor else 0 end) as efectivo,
       sum(case when tipo='gary'     then valor else 0 end) as gary,
       sum(case when tipo='especie'  then valor else 0 end) as ventas_especie,
       sum(valor) as total,
       count(*)   as registros
from public.v_registros_con_venta
group by 1,2 order by total desc;

create view public.v_resumen_departamento
with (security_invoker = true) as
select coalesce(departamento,'(sin departamento)') as departamento,
       sum(valor) as total, count(*) as registros
from public.v_registros_con_venta
group by 1 order by total desc;

create view public.v_resumen_unidad
with (security_invoker = true) as
select movil, usuario,
       sum(valor) as total, count(*) as registros,
       min(fecha) as desde, max(fecha) as hasta
from public.v_registros_con_venta
group by movil, usuario order by total desc;
