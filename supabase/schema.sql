
create extension if not exists pgcrypto;

create table if not exists public.proveedores (
  id uuid primary key default gen_random_uuid(),
  nombre_comercial text not null unique,
  razon_social text,
  rfc text,
  contacto text,
  telefono text,
  correo text,
  condiciones_pago text,
  activo boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.productos (
  id uuid primary key default gen_random_uuid(),
  clave text,
  descripcion text not null,
  presentacion text,
  unidad_compra text,
  categoria text,
  activo boolean not null default true,
  created_at timestamptz not null default now()
);
create unique index if not exists productos_clave_unique
on public.productos (clave) where clave is not null and clave <> '';

create table if not exists public.proveedor_productos (
  id uuid primary key default gen_random_uuid(),
  proveedor_id uuid not null references public.proveedores(id),
  producto_id uuid not null references public.productos(id),
  unidad_compra text,
  disponibilidad text not null default 'sin_confirmar',
  activo boolean not null default true,
  created_at timestamptz not null default now(),
  unique (proveedor_id, producto_id)
);

create table if not exists public.cotizaciones (
  id uuid primary key default gen_random_uuid(),
  proveedor_producto_id uuid not null references public.proveedor_productos(id),
  fecha_cotizacion date not null default current_date,
  precio_original numeric(14,4),
  tipo_precio_original text not null default 'sin_iva'
    check (tipo_precio_original in ('sin_iva','con_iva')),
  precio_sin_iva numeric(14,4),
  tasa_iva numeric(5,4) not null default 0.1600,
  disponibilidad text not null default 'sin_confirmar',
  vigencia_hasta date,
  observaciones text,
  fuente_hoja text,
  fuente_fila integer,
  created_at timestamptz not null default now(),
  check (precio_original is null or precio_original >= 0),
  check (precio_sin_iva is null or precio_sin_iva >= 0)
);

create or replace function public.calcular_precio_sin_iva()
returns trigger language plpgsql as $$
begin
  if new.precio_original is not null then
    if new.tipo_precio_original = 'con_iva' then
      new.precio_sin_iva := round(new.precio_original / (1 + new.tasa_iva), 4);
    else
      new.precio_sin_iva := new.precio_original;
    end if;
  end if;
  return new;
end;
$$;
drop trigger if exists trg_calcular_precio_sin_iva on public.cotizaciones;
create trigger trg_calcular_precio_sin_iva
before insert or update of precio_original, tipo_precio_original, tasa_iva
on public.cotizaciones for each row execute function public.calcular_precio_sin_iva();

create table if not exists public.listas_compra (
  id uuid primary key default gen_random_uuid(),
  folio text not null unique,
  nombre text,
  fecha date not null default current_date,
  estado text not null default 'borrador'
    check (estado in ('borrador','autorizada','enviada','recibida','cancelada')),
  observaciones text,
  created_at timestamptz not null default now()
);

create table if not exists public.detalle_lista_compra (
  id uuid primary key default gen_random_uuid(),
  lista_id uuid not null references public.listas_compra(id) on delete cascade,
  producto_id uuid not null references public.productos(id),
  proveedor_id uuid references public.proveedores(id),
  cantidad numeric(14,3) not null default 1 check (cantidad > 0),
  precio_unitario_sin_iva numeric(14,4),
  cotizacion_id uuid references public.cotizaciones(id),
  observaciones text,
  created_at timestamptz not null default now()
);

create table if not exists public.ordenes_compra (
  id uuid primary key default gen_random_uuid(),
  lista_id uuid not null references public.listas_compra(id),
  proveedor_id uuid not null references public.proveedores(id),
  folio text not null unique,
  fecha date not null default current_date,
  estado text not null default 'borrador'
    check (estado in ('borrador','autorizada','enviada','recibida','cancelada')),
  created_at timestamptz not null default now()
);

create table if not exists public.detalle_orden_compra (
  id uuid primary key default gen_random_uuid(),
  orden_id uuid not null references public.ordenes_compra(id) on delete cascade,
  producto_id uuid not null references public.productos(id),
  cantidad numeric(14,3) not null check (cantidad > 0),
  precio_unitario_sin_iva numeric(14,4) not null,
  tasa_iva numeric(5,4) not null default 0.1600,
  created_at timestamptz not null default now()
);

alter table public.proveedores enable row level security;
alter table public.productos enable row level security;
alter table public.proveedor_productos enable row level security;
alter table public.cotizaciones enable row level security;
alter table public.listas_compra enable row level security;
alter table public.detalle_lista_compra enable row level security;
alter table public.ordenes_compra enable row level security;
alter table public.detalle_orden_compra enable row level security;

-- Starter policy: authenticated BCLEAN users can manage procurement data.
do $$ declare t text; begin
  foreach t in array array['proveedores','productos','proveedor_productos','cotizaciones',
    'listas_compra','detalle_lista_compra','ordenes_compra','detalle_orden_compra']
  loop
    execute format('drop policy if exists "authenticated_all_%s" on public.%I', t, t);
    execute format('create policy "authenticated_all_%s" on public.%I for all to authenticated using (true) with check (true)', t, t);
  end loop;
end $$;

create or replace view public.v_comparador_proveedores as
select p.id as producto_id, p.clave, p.descripcion, pr.id as proveedor_id,
       pr.nombre_comercial as proveedor, c.id as cotizacion_id,
       c.fecha_cotizacion, c.precio_sin_iva, c.disponibilidad, c.vigencia_hasta
from public.cotizaciones c
join public.proveedor_productos pp on pp.id = c.proveedor_producto_id and pp.activo
join public.productos p on p.id = pp.producto_id and p.activo
join public.proveedores pr on pr.id = pp.proveedor_id and pr.activo
where c.precio_sin_iva is not null;
