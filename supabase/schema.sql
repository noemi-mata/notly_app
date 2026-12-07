-- =====================================================================
--  NOTLY · Esquema completo de Supabase
--  Cópialo TODO en Supabase › SQL Editor › New query › Run.
--  Se puede volver a correr: primero borra lo anterior (sección 0).
-- =====================================================================

-- ---------------------------------------------------------------------
-- 0. Limpieza (para volver a correr el script desde cero)
-- ---------------------------------------------------------------------
drop trigger if exists al_crear_usuario on auth.users;
drop trigger if exists al_cambiar_correo on auth.users;
drop table if exists public.notificaciones, public.dispositivos, public.bitacora,
  public.favoritos, public.descargas, public.solicitudes, public.reportes,
  public.apuntes, public.materias, public.moderador_clases, public.membresias,
  public.clases, public.perfiles cascade;

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- 1. Tablas
-- ---------------------------------------------------------------------

-- Perfil público de cada cuenta. La contraseña la guarda Supabase Auth
-- (con hash); aquí nunca se guarda.
-- No tiene llave foránea a auth.users a propósito: al eliminar la cuenta
-- se borra el usuario de Auth pero el perfil queda como "Cuenta eliminada"
-- para no romper los apuntes que ya existían (baja lógica).
create table public.perfiles (
  id uuid primary key,
  nombre text not null,
  correo text not null,
  rol text not null default 'usuario'
    check (rol in ('usuario', 'moderador', 'administrador')),
  suspendido boolean not null default false,
  motivo_suspension text not null default '',
  creado_en timestamptz not null default now(),
  eliminado_en timestamptz
);

create table public.clases (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  grupo text not null,
  color bigint not null,
  docente_id uuid references public.perfiles (id) on delete set null,
  codigo text not null unique,
  codigo_vence_en timestamptz not null,
  codigo_activo boolean not null default true,
  privada boolean not null default false,
  revisar_apuntes boolean not null default false, -- ya no se usa
  creador_id uuid not null references public.perfiles (id),
  creada_en timestamptz not null default now(),
  archivada_en timestamptz,
  eliminada_en timestamptz
);

-- Rol de cada persona DENTRO de una clase.
create table public.membresias (
  clase_id uuid not null references public.clases (id) on delete cascade,
  usuario_id uuid not null references public.perfiles (id) on delete cascade,
  rol text not null default 'miembro'
    check (rol in ('administrador', 'moderador', 'miembro')),
  fecha_ingreso timestamptz not null default now(),
  oculta boolean not null default false,
  primary key (clase_id, usuario_id)
);

-- Clases que el ADMINISTRADOR global le asigna a cada MODERADOR global.
create table public.moderador_clases (
  moderador_id uuid not null references public.perfiles (id) on delete cascade,
  clase_id uuid not null references public.clases (id) on delete cascade,
  asignado_por uuid references public.perfiles (id),
  asignado_en timestamptz not null default now(),
  primary key (moderador_id, clase_id)
);

create table public.materias (
  id uuid primary key default gen_random_uuid(),
  clase_id uuid not null references public.clases (id) on delete cascade,
  nombre text not null,
  docente text not null default '',
  grupo text not null default '',
  color bigint not null,
  es_unidad boolean not null default false,
  archivada boolean not null default false
);

create table public.apuntes (
  id uuid primary key default gen_random_uuid(),
  clase_id uuid not null references public.clases (id) on delete cascade,
  materia_id uuid not null references public.materias (id),
  tema text not null,
  descripcion text not null default '',
  tipo text not null,
  origen text not null,
  autor_id uuid not null references public.perfiles (id),
  nombre_archivo text not null,
  tamano_bytes bigint not null,
  paginas int not null default 1,
  fecha timestamptz not null default now(),
  editado_en timestamptz,
  version int not null default 1,
  estado text not null default 'publicado'
    check (estado in ('pendiente', 'publicado', 'rechazado', 'oculto', 'retirado')),
  nota_moderacion text not null default '',
  moderado_por uuid references public.perfiles (id),
  moderado_en timestamptz,
  rutas text[] not null default '{}'
);

create table public.reportes (
  id uuid primary key default gen_random_uuid(),
  apunte_id uuid not null references public.apuntes (id) on delete cascade,
  reportante_id uuid not null references public.perfiles (id),
  motivo text not null,
  comentario text not null default '',
  fecha timestamptz not null default now(),
  estado text not null default 'pendiente' check (estado in ('pendiente', 'resuelto')),
  resolucion text check (resolucion in ('conservar', 'ocultar', 'retirar')),
  nota_resolucion text not null default '',
  revisor_id uuid references public.perfiles (id),
  resuelto_en timestamptz
);

create table public.solicitudes (
  id uuid primary key default gen_random_uuid(),
  clase_id uuid not null references public.clases (id) on delete cascade,
  usuario_id uuid not null references public.perfiles (id) on delete cascade,
  -- Copia del nombre: quien solicita aún no puede ver la clase.
  clase_nombre text not null default '',
  fecha timestamptz not null default now(),
  estado text not null default 'pendiente'
    check (estado in ('pendiente', 'aprobada', 'rechazada'))
);

create table public.descargas (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.perfiles (id) on delete cascade,
  apunte_id uuid not null references public.apuntes (id) on delete cascade,
  fecha timestamptz not null default now()
);

create table public.favoritos (
  usuario_id uuid not null references public.perfiles (id) on delete cascade,
  apunte_id uuid not null references public.apuntes (id) on delete cascade,
  fecha timestamptz not null default now(),
  primary key (usuario_id, apunte_id)
);

-- Quién moderó qué y cuándo.
create table public.bitacora (
  id uuid primary key default gen_random_uuid(),
  fecha timestamptz not null default now(),
  actor_id uuid not null references public.perfiles (id),
  accion text not null,
  apunte_id uuid references public.apuntes (id) on delete set null,
  usuario_id uuid references public.perfiles (id) on delete set null,
  reporte_id uuid references public.reportes (id) on delete set null,
  clase_id uuid references public.clases (id) on delete set null,
  detalle text not null default ''
);

-- Teléfonos registrados para recibir notificaciones (token de FCM).
create table public.dispositivos (
  token text primary key,
  usuario_id uuid not null references public.perfiles (id) on delete cascade,
  plataforma text not null default 'android',
  actualizado_en timestamptz not null default now()
);

-- Cada fila nueva se manda como notificación push al teléfono
-- (webhook -> Edge Function "enviar-push").
create table public.notificaciones (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.perfiles (id) on delete cascade,
  titulo text not null,
  cuerpo text not null,
  datos jsonb not null default '{}',
  leida boolean not null default false,
  creada_en timestamptz not null default now()
);

create index on public.membresias (usuario_id);
create index on public.apuntes (clase_id);
create index on public.reportes (apunte_id);
create index on public.notificaciones (usuario_id, creada_en desc);

-- ---------------------------------------------------------------------
-- 2. Funciones de permisos (se usan en las políticas RLS)
-- ---------------------------------------------------------------------

-- Rol global de quien hace la petición (null si está suspendido o eliminado).
create or replace function public.mi_rol() returns text
language sql stable security definer set search_path = public as $$
  select rol from perfiles
  where id = auth.uid() and not suspendido and eliminado_en is null
$$;

create or replace function public.es_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(mi_rol() = 'administrador', false)
$$;

create or replace function public.es_moderador_global() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(mi_rol() in ('moderador', 'administrador'), false)
$$;

create or replace function public.rol_en_clase(p_clase uuid) returns text
language sql stable security definer set search_path = public as $$
  select rol from membresias where clase_id = p_clase and usuario_id = auth.uid()
$$;

create or replace function public.es_miembro(p_clase uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select mi_rol() is not null and exists (
    select 1 from membresias where clase_id = p_clase and usuario_id = auth.uid())
$$;

-- Administrador o moderador DE LA CLASE.
create or replace function public.gestiona_clase(p_clase uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select mi_rol() is not null
    and coalesce(rol_en_clase(p_clase) in ('administrador', 'moderador'), false)
$$;

-- Administrador global: todas las clases.
-- Moderador global: solo las clases que el administrador le asignó.
create or replace function public.modera_clase(p_clase uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select es_admin() or (es_moderador_global() and exists (
    select 1 from moderador_clases
    where moderador_id = auth.uid() and clase_id = p_clase))
$$;

create or replace function public.puede_ver_clase(p_clase uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select es_miembro(p_clase) or modera_clase(p_clase)
$$;

create or replace function public.clase_de_apunte(p_apunte uuid) returns uuid
language sql stable security definer set search_path = public as $$
  select clase_id from apuntes where id = p_apunte
$$;

-- ---------------------------------------------------------------------
-- 3. Triggers de cuentas y protección de datos
-- ---------------------------------------------------------------------

-- Al registrarse en Auth se crea su perfil.
create or replace function public.crear_perfil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into perfiles (id, nombre, correo)
  values (new.id,
          coalesce(nullif(new.raw_user_meta_data ->> 'nombre', ''),
                   split_part(new.email, '@', 1)),
          new.email)
  on conflict (id) do nothing;
  return new;
end $$;

create trigger al_crear_usuario after insert on auth.users
for each row execute function public.crear_perfil();

-- Si cambia el correo (ya confirmado) se copia al perfil.
create or replace function public.sincronizar_correo() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update perfiles set correo = new.email where id = new.id;
  return new;
end $$;

create trigger al_cambiar_correo after update of email on auth.users
for each row when (old.email is distinct from new.email)
execute function public.sincronizar_correo();

-- Nadie puede subirse de rol ni quitarse una suspensión desde la app.
create or replace function public.proteger_perfil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  -- SQL Editor / funciones internas: sin restricciones.
  if auth.uid() is null or current_setting('notly.interno', true) = '1' then
    return new;
  end if;
  new.id := old.id;
  new.creado_en := old.creado_en;
  new.eliminado_en := old.eliminado_en;
  if not es_admin() then
    new.rol := old.rol;
  end if;
  -- Moderadores suspenden usuarios; el administrador, a cualquiera.
  if not (es_admin() or (es_moderador_global() and old.rol = 'usuario'))
     or old.id = auth.uid() then
    new.suspendido := old.suspendido;
    new.motivo_suspension := old.motivo_suspension;
  end if;
  if old.id <> auth.uid() then
    new.nombre := old.nombre;
    new.correo := old.correo;
  end if;
  return new;
end $$;

create trigger proteger_perfil before update on public.perfiles
for each row execute function public.proteger_perfil();

-- Al crear una clase, su creador queda como administrador de la clase.
create or replace function public.creador_es_admin() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into membresias (clase_id, usuario_id, rol)
  values (new.id, new.creador_id, 'administrador')
  on conflict do nothing;
  return new;
end $$;

create trigger creador_es_admin after insert on public.clases
for each row execute function public.creador_es_admin();

-- Solo el administrador de la clase cambia roles dentro de la clase.
create or replace function public.proteger_membresia() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or current_setting('notly.interno', true) = '1' then
    return new;
  end if;
  if coalesce(rol_en_clase(old.clase_id), '') <> 'administrador' then
    new.rol := old.rol;
  end if;
  if old.usuario_id <> auth.uid() then
    new.oculta := old.oculta;
  end if;
  return new;
end $$;

create trigger proteger_membresia before update on public.membresias
for each row execute function public.proteger_membresia();

-- Estado de un apunte:
-- - Al subirlo se publica DIRECTO (no hay revisión previa).
-- - Solo pasa a revisión ('pendiente') cuando alguien lo reporta; mientras
--   tanto la clase no lo ve.
-- - El autor solo puede retirarlo; publicar, ocultar o retirar por un
--   reporte lo decide la moderación.
create or replace function public.reglas_apunte() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  autoridad boolean;
begin
  if auth.uid() is null or current_setting('notly.interno', true) = '1' then
    return new;
  end if;
  autoridad := gestiona_clase(new.clase_id) or modera_clase(new.clase_id);

  if tg_op = 'INSERT' then
    new.autor_id := auth.uid();
    new.estado := 'publicado';
    return new;
  end if;

  if not autoridad then
    if new.estado <> old.estado and new.estado <> 'retirado' then
      new.estado := old.estado;
    end if;
    new.nota_moderacion := old.nota_moderacion;
    new.moderado_por := old.moderado_por;
    new.moderado_en := old.moderado_en;
  end if;
  new.autor_id := old.autor_id;
  return new;
end $$;

create trigger reglas_apunte before insert or update on public.apuntes
for each row execute function public.reglas_apunte();

-- Si un apunte se retira, sus reportes pendientes quedan resueltos.
create or replace function public.resolver_reportes_retirado() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.estado = 'retirado' and old.estado <> 'retirado' then
    update reportes
    set estado = 'resuelto', resolucion = 'retirar',
        nota_resolucion = case when auth.uid() = new.autor_id
                               then 'El autor retiró el apunte'
                               else new.nota_moderacion end,
        revisor_id = auth.uid(), resuelto_en = now()
    where apunte_id = new.id and estado = 'pendiente';
  end if;
  return new;
end $$;

create trigger resolver_reportes_retirado after update on public.apuntes
for each row execute function public.resolver_reportes_retirado();

-- ---------------------------------------------------------------------
-- 4. Funciones que llama la app (RPC)
-- ---------------------------------------------------------------------

-- Busca una clase por su código (antes de unirse no se puede ver la tabla).
create or replace function public.buscar_clase_por_codigo(p_codigo text)
returns table (id uuid, nombre text, grupo text, color bigint, privada boolean,
               docente text, miembros bigint, vigente boolean)
language sql stable security definer set search_path = public as $$
  select c.id, c.nombre, c.grupo, c.color, c.privada,
         coalesce(p.nombre, ''),
         (select count(*) from membresias m where m.clase_id = c.id),
         c.codigo_activo and c.codigo_vence_en > now()
  from clases c
  left join perfiles p on p.id = c.docente_id
  where c.eliminada_en is null
    and replace(upper(c.codigo), '-', '') =
        replace(replace(upper(p_codigo), '-', ''), ' ', '')
  limit 1
$$;

-- Unirse con el código: pública -> entra; privada -> solicitud.
create or replace function public.unirse_clase(p_codigo text) returns text
language plpgsql security definer set search_path = public as $$
declare
  c clases;
begin
  if mi_rol() is null then
    raise exception 'Tu cuenta no puede unirse a clases';
  end if;
  select * into c from clases
  where eliminada_en is null
    and replace(upper(codigo), '-', '') =
        replace(replace(upper(p_codigo), '-', ''), ' ', '');
  if c.id is null or not c.codigo_activo or c.codigo_vence_en <= now() then
    raise exception 'El código no es válido, venció o fue revocado';
  end if;
  if exists (select 1 from membresias where clase_id = c.id and usuario_id = auth.uid()) then
    return 'miembro';
  end if;
  if c.privada then
    if not exists (select 1 from solicitudes where clase_id = c.id
                   and usuario_id = auth.uid() and estado = 'pendiente') then
      insert into solicitudes (clase_id, usuario_id, clase_nombre)
      values (c.id, auth.uid(), c.nombre);
    end if;
    return 'solicitud';
  end if;
  insert into membresias (clase_id, usuario_id, rol) values (c.id, auth.uid(), 'miembro');
  return 'miembro';
end $$;

create or replace function public.responder_solicitud(p_id uuid, p_aprobar boolean)
returns void language plpgsql security definer set search_path = public as $$
declare
  s solicitudes;
begin
  select * into s from solicitudes where id = p_id;
  if s.id is null or not gestiona_clase(s.clase_id) then
    raise exception 'No puedes responder esta solicitud';
  end if;
  update solicitudes
  set estado = case when p_aprobar then 'aprobada' else 'rechazada' end
  where id = p_id;
  if p_aprobar then
    insert into membresias (clase_id, usuario_id, rol)
    values (s.clase_id, s.usuario_id, 'miembro') on conflict do nothing;
  end if;
end $$;

-- Eliminar la propia cuenta. El administrador global NO puede.
create or replace function public.eliminar_mi_cuenta(p_retirar_apuntes boolean)
returns void language plpgsql security definer set search_path = public as $$
declare
  yo uuid := auth.uid();
begin
  if yo is null then raise exception 'Sin sesión'; end if;
  if exists (select 1 from perfiles where id = yo and rol = 'administrador') then
    raise exception 'El administrador no puede eliminar su cuenta';
  end if;
  if exists (
    select 1 from membresias m
    where m.usuario_id = yo and m.rol = 'administrador'
      and (select count(*) from membresias x
           where x.clase_id = m.clase_id and x.rol = 'administrador') = 1
      and (select count(*) from membresias x where x.clase_id = m.clase_id) > 1
  ) then
    raise exception 'Eres el único administrador de una clase con miembros. Asigna otro administrador primero';
  end if;
  perform set_config('notly.interno', '1', true);
  if p_retirar_apuntes then
    update apuntes set estado = 'retirado' where autor_id = yo;
  end if;
  delete from membresias where usuario_id = yo;
  delete from favoritos where usuario_id = yo;
  delete from descargas where usuario_id = yo;
  delete from solicitudes where usuario_id = yo;
  delete from dispositivos where usuario_id = yo;
  delete from moderador_clases where moderador_id = yo;
  update perfiles
  set nombre = 'Cuenta eliminada', correo = 'eliminada-' || yo || '@notly.local',
      eliminado_en = now()
  where id = yo;
  delete from auth.users where id = yo;
end $$;

-- ---------------------------------------------------------------------
-- 5. Notificaciones automáticas (cada una llega como push)
-- ---------------------------------------------------------------------

create or replace function public.notificar(p_usuario uuid, p_titulo text,
  p_cuerpo text, p_datos jsonb default '{}')
returns void language sql security definer set search_path = public as $$
  insert into notificaciones (usuario_id, titulo, cuerpo, datos)
  select p_usuario, p_titulo, p_cuerpo, p_datos
  where p_usuario is not null
$$;

-- Apuntes: nuevo publicado -> miembros; cambio de estado -> autor.
create or replace function public.notificar_apunte() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  nombre_clase text;
  publicado_ahora boolean;
begin
  select nombre into nombre_clase from clases where id = new.clase_id;
  -- Solo se avisa a la clase cuando el apunte es nuevo.
  publicado_ahora := tg_op = 'INSERT' and new.estado = 'publicado';

  if publicado_ahora then
    insert into notificaciones (usuario_id, titulo, cuerpo, datos)
    select m.usuario_id, 'Nuevo apunte en ' || nombre_clase, new.tema,
           jsonb_build_object('tipo', 'apunte', 'id', new.id)
    from membresias m
    where m.clase_id = new.clase_id and m.usuario_id <> new.autor_id
      and not m.oculta;
  end if;

  if tg_op = 'UPDATE' and new.estado <> old.estado
     and auth.uid() is distinct from new.autor_id then
    perform notificar(new.autor_id,
      case new.estado
        when 'publicado' then 'Tu apunte sigue publicado'
        when 'pendiente' then 'Tu apunte está en revisión'
        when 'rechazado' then 'Tu apunte fue rechazado'
        when 'oculto' then 'Moderación ocultó tu apunte'
        when 'retirado' then 'Moderación retiró tu apunte'
        else 'Tu apunte cambió de estado' end,
      new.tema || case when new.estado = 'pendiente'
                       then ': alguien lo reportó. No se verá en la clase mientras se revisa'
                       when new.nota_moderacion <> '' then ': ' || new.nota_moderacion
                       else '' end,
      jsonb_build_object('tipo', 'apunte', 'id', new.id));
  end if;
  return new;
end $$;

create trigger notificar_apunte after insert or update on public.apuntes
for each row execute function public.notificar_apunte();

-- Solicitudes: nueva -> administración de la clase; respuesta -> solicitante.
create or replace function public.notificar_solicitud() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  nombre_clase text;
  quien text;
begin
  select nombre into nombre_clase from clases where id = new.clase_id;
  if tg_op = 'INSERT' then
    select nombre into quien from perfiles where id = new.usuario_id;
    insert into notificaciones (usuario_id, titulo, cuerpo, datos)
    select m.usuario_id, 'Solicitud para entrar a ' || nombre_clase,
           coalesce(quien, 'Alguien') || ' quiere unirse',
           jsonb_build_object('tipo', 'solicitud', 'id', new.id)
    from membresias m
    where m.clase_id = new.clase_id and m.rol in ('administrador', 'moderador');
  elsif new.estado <> old.estado then
    perform notificar(new.usuario_id,
      case when new.estado = 'aprobada' then 'Te aceptaron en ' || nombre_clase
           else 'Rechazaron tu solicitud a ' || nombre_clase end,
      case when new.estado = 'aprobada' then 'Ya puedes ver sus apuntes'
           else 'Puedes volver a intentarlo con el código' end,
      jsonb_build_object('tipo', 'clase', 'id', new.clase_id));
  end if;
  return new;
end $$;

create trigger notificar_solicitud after insert or update on public.solicitudes
for each row execute function public.notificar_solicitud();

-- Reportes: nuevo -> moderadores asignados y administradores; resuelto -> quien reportó.
create or replace function public.notificar_reporte() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  a apuntes;
begin
  select * into a from apuntes where id = new.apunte_id;
  if tg_op = 'INSERT' then
    insert into notificaciones (usuario_id, titulo, cuerpo, datos)
    select distinct p.id, 'Nuevo reporte', a.tema,
           jsonb_build_object('tipo', 'reporte', 'id', new.id)
    from perfiles p
    where p.eliminado_en is null and (
      p.rol = 'administrador' or (p.rol = 'moderador' and exists (
        select 1 from moderador_clases mc
        where mc.moderador_id = p.id and mc.clase_id = a.clase_id)));
  elsif new.estado = 'resuelto' and old.estado <> 'resuelto' then
    perform notificar(new.reportante_id, 'Tu reporte fue revisado',
      a.tema || ' · ' || case new.resolucion
        when 'conservar' then 'se conservó el apunte'
        when 'ocultar' then 'se ocultó el apunte'
        else 'se retiró el apunte' end,
      jsonb_build_object('tipo', 'reporte', 'id', new.id));
  end if;
  return new;
end $$;

create trigger notificar_reporte after insert or update on public.reportes
for each row execute function public.notificar_reporte();

-- Un reporte manda el apunte a revisión: deja de verse en la clase (solo lo
-- ven su autor y moderación) hasta que moderación decida.
create or replace function public.reporte_a_revision() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  perform set_config('notly.interno', '1', true);
  update apuntes set estado = 'pendiente'
  where id = new.apunte_id and estado = 'publicado';
  perform set_config('notly.interno', '0', true);
  return new;
end $$;

create trigger reporte_a_revision after insert on public.reportes
for each row execute function public.reporte_a_revision();

-- Asignación de clases a un moderador.
create or replace function public.notificar_asignacion() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  perform notificar(new.moderador_id, 'Te asignaron una clase para moderar',
    (select nombre from clases where id = new.clase_id),
    jsonb_build_object('tipo', 'clase', 'id', new.clase_id));
  return new;
end $$;

create trigger notificar_asignacion after insert on public.moderador_clases
for each row execute function public.notificar_asignacion();

-- ---------------------------------------------------------------------
-- 6. Seguridad por filas (RLS)
-- ---------------------------------------------------------------------
alter table public.perfiles enable row level security;
alter table public.clases enable row level security;
alter table public.membresias enable row level security;
alter table public.moderador_clases enable row level security;
alter table public.materias enable row level security;
alter table public.apuntes enable row level security;
alter table public.reportes enable row level security;
alter table public.solicitudes enable row level security;
alter table public.descargas enable row level security;
alter table public.favoritos enable row level security;
alter table public.bitacora enable row level security;
alter table public.dispositivos enable row level security;
alter table public.notificaciones enable row level security;

-- perfiles: todos ven nombres; cada quien edita el suyo; moderación suspende.
create policy perfiles_ver on public.perfiles for select to authenticated using (true);
create policy perfiles_editar on public.perfiles for update to authenticated
  using (id = auth.uid() or es_moderador_global())
  with check (id = auth.uid() or es_moderador_global());

-- clases
create policy clases_ver on public.clases for select to authenticated
  using (puede_ver_clase(id));
create policy clases_crear on public.clases for insert to authenticated
  with check (creador_id = auth.uid() and mi_rol() is not null);
create policy clases_editar on public.clases for update to authenticated
  using (gestiona_clase(id) or modera_clase(id))
  with check (gestiona_clase(id) or modera_clase(id));

-- membresías
create policy membresias_ver on public.membresias for select to authenticated
  using (puede_ver_clase(clase_id));
create policy membresias_editar on public.membresias for update to authenticated
  using (usuario_id = auth.uid() or rol_en_clase(clase_id) = 'administrador');
create policy membresias_borrar on public.membresias for delete to authenticated
  using (usuario_id = auth.uid() or rol_en_clase(clase_id) = 'administrador');

-- asignaciones de moderadores (solo el administrador las cambia)
create policy asignaciones_ver on public.moderador_clases for select to authenticated
  using (moderador_id = auth.uid() or es_admin());
create policy asignaciones_crear on public.moderador_clases for insert to authenticated
  with check (es_admin());
create policy asignaciones_borrar on public.moderador_clases for delete to authenticated
  using (es_admin());

-- materias
create policy materias_ver on public.materias for select to authenticated
  using (puede_ver_clase(clase_id));
create policy materias_crear on public.materias for insert to authenticated
  with check (gestiona_clase(clase_id) or modera_clase(clase_id));
create policy materias_editar on public.materias for update to authenticated
  using (gestiona_clase(clase_id) or modera_clase(clase_id));
create policy materias_borrar on public.materias for delete to authenticated
  using (gestiona_clase(clase_id) or modera_clase(clase_id));

-- apuntes: solo miembros autorizados de la clase
create policy apuntes_ver on public.apuntes for select to authenticated
  using (
    modera_clase(clase_id)
    or (es_miembro(clase_id) and (estado = 'publicado' or autor_id = auth.uid()))
  );
create policy apuntes_crear on public.apuntes for insert to authenticated
  with check (es_miembro(clase_id));
create policy apuntes_editar on public.apuntes for update to authenticated
  using (autor_id = auth.uid() or gestiona_clase(clase_id) or modera_clase(clase_id));

-- reportes
create policy reportes_ver on public.reportes for select to authenticated
  using (reportante_id = auth.uid() or modera_clase(clase_de_apunte(apunte_id)));
create policy reportes_crear on public.reportes for insert to authenticated
  with check (reportante_id = auth.uid() and es_miembro(clase_de_apunte(apunte_id)));
create policy reportes_editar on public.reportes for update to authenticated
  using (modera_clase(clase_de_apunte(apunte_id)));

-- solicitudes
create policy solicitudes_ver on public.solicitudes for select to authenticated
  using (usuario_id = auth.uid() or gestiona_clase(clase_id));
create policy solicitudes_borrar on public.solicitudes for delete to authenticated
  using (usuario_id = auth.uid());

-- descargas y favoritos: cada quien los suyos
create policy descargas_propias on public.descargas for all to authenticated
  using (usuario_id = auth.uid()) with check (usuario_id = auth.uid());
create policy favoritos_propios on public.favoritos for all to authenticated
  using (usuario_id = auth.uid()) with check (usuario_id = auth.uid());

-- bitácora
create policy bitacora_ver on public.bitacora for select to authenticated
  using (es_moderador_global());
create policy bitacora_crear on public.bitacora for insert to authenticated
  with check (actor_id = auth.uid());

-- dispositivos y notificaciones: cada quien los suyos
create policy dispositivos_propios on public.dispositivos for all to authenticated
  using (usuario_id = auth.uid()) with check (usuario_id = auth.uid());
create policy notificaciones_ver on public.notificaciones for select to authenticated
  using (usuario_id = auth.uid());
create policy notificaciones_marcar on public.notificaciones for update to authenticated
  using (usuario_id = auth.uid());
create policy notificaciones_borrar on public.notificaciones for delete to authenticated
  using (usuario_id = auth.uid());

-- ---------------------------------------------------------------------
-- 7. Tiempo real (la app se actualiza sola cuando algo cambia)
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['perfiles','clases','membresias','moderador_clases',
    'materias','apuntes','reportes','solicitudes','favoritos','descargas',
    'bitacora','notificaciones']
  loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- 8. Almacenamiento de archivos (bucket privado "apuntes")
--    Ruta de cada archivo: <clase_id>/<apunte_id>/v<versión>/<archivo>
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit)
values ('apuntes', 'apuntes', false, 20971520)
on conflict (id) do update set public = false, file_size_limit = 20971520;

drop policy if exists apuntes_archivos_ver on storage.objects;
drop policy if exists apuntes_archivos_subir on storage.objects;

create policy apuntes_archivos_ver on storage.objects for select to authenticated
  using (bucket_id = 'apuntes'
         and public.puede_ver_clase(((storage.foldername(name))[1])::uuid));
create policy apuntes_archivos_subir on storage.objects for insert to authenticated
  with check (bucket_id = 'apuntes'
              and public.es_miembro(((storage.foldername(name))[1])::uuid));

-- ---------------------------------------------------------------------
-- 9. Primer administrador (córrelo DESPUÉS de registrarte en la app)
-- ---------------------------------------------------------------------
-- update public.perfiles set rol = 'administrador' where correo = 'tucorreo@gmail.com';
