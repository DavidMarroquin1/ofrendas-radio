-- =========================================================
-- Actualización 3: base de datos de hermanos del Grupo Gary
-- Pegar en: Supabase > SQL Editor > New query > Run
-- (Se puede correr más de una vez sin problema.)
-- =========================================================

create table if not exists public.gary_miembros (
  id             bigint generated always as identity primary key,
  codigo         text unique,                 -- código del hermano, p. ej. G-0001
  nombre         text not null,
  telefono       text,
  departamento   text,
  municipio      text,
  aldea          text,
  cuota          numeric(12,2) default 0,     -- ofrenda mensual comprometida
  fecha_ingreso  date default current_date,
  activo         boolean default true,
  notas          text,
  creado_en      timestamptz default now()
);
create index if not exists gary_miembros_nombre_idx on public.gary_miembros (nombre);

-- Solo usuarios con sesión (plataforma y cuentas de las unidades) pueden ver o cambiar a los hermanos.
alter table public.gary_miembros enable row level security;
drop policy if exists "gary_miembros_auth" on public.gary_miembros;
create policy "gary_miembros_auth" on public.gary_miembros for all to authenticated using (true) with check (true);
revoke all on public.gary_miembros from anon;
grant select, insert, update, delete on public.gary_miembros to authenticated;

-- Vínculo de cada ofrenda del Grupo Gary con el hermano
alter table public.registros add column if not exists miembro_id bigint;
alter table public.registros add column if not exists gary_nuevo boolean default false;
create index if not exists registros_miembro_idx on public.registros (miembro_id);

-- Aportes por hermano y mes
create or replace view public.v_gary_aportes
with (security_invoker = true) as
select m.id, m.codigo, m.nombre, m.municipio, m.aldea, m.cuota,
       coalesce(nullif(r.mes,''), to_char(r.fecha,'YYYY-MM')) as mes,
       sum(r.monto) as aportado, count(*) as ofrendas
from public.gary_miembros m
join public.registros r on r.tipo = 'gary' and r.miembro_id = m.id
group by 1,2,3,4,5,6,7
order by mes desc, nombre;
