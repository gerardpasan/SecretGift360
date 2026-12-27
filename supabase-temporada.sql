-- SecretGift360 · Avisos al móvil para los recordatorios de temporada (activados por defecto desde la v29; solo con los avisos permitidos).
-- Solo se guarda el móvil mientras están activados. La función sg360-push los envía; las claves VAPID se generan allí la primera vez.
create table if not exists public.sg360_push_cfg(k text primary key, v jsonb not null);
alter table public.sg360_push_cfg enable row level security;
revoke all on public.sg360_push_cfg from anon, authenticated;
insert into public.sg360_push_cfg(k,v) values ('cron', jsonb_build_object('t', encode(extensions.gen_random_bytes(32),'hex'))) on conflict (k) do nothing;

create table if not exists public.sg360_temp_subs(
  endpoint text primary key, p256dh text not null, auth text not null,
  creado timestamptz not null default now(), usado timestamptz not null default now());
create table if not exists public.sg360_temporada(
  id text primary key check (id ~ '^[a-z0-9_-]{2,40}$'),
  dia text not null check (dia ~ '^(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'),
  titulo text not null check (length(titulo) between 1 and 60),
  cuerpo text not null check (length(cuerpo) between 1 and 200),
  url text not null default '#inicio' check (url ~ '^#[a-z0-9-]{1,40}$'),
  activo boolean not null default true);
create table if not exists public.sg360_temporada_env(
  endpoint text not null, id text not null, anio int not null, enviado timestamptz not null default now(),
  primary key(endpoint,id,anio));
create index if not exists sg360_temporada_env_ep on public.sg360_temporada_env(endpoint, enviado);
alter table public.sg360_temp_subs enable row level security;
alter table public.sg360_temporada enable row level security;
alter table public.sg360_temporada_env enable row level security;
revoke all on public.sg360_temp_subs, public.sg360_temporada, public.sg360_temporada_env from anon, authenticated;

insert into public.sg360_temporada(id,dia,titulo,cuerpo,url) values
('amigo-1','11-10','🎄 ¿Organizamos el amigo invisible?','Monta el sorteo de la familia o del trabajo con tiempo y que todos piensen bien su regalo.','#amigos'),
('amigo-2','11-24','🎁 Un mes para Navidad','¿Ya tenéis el amigo invisible? Se hace en un minuto.','#amigos'),
('reyes-1','12-15','👑 Escribe tu carta a los Reyes','Haz tu lista de deseos y compártela antes de que empiecen las compras.','#listas'),
('reyes-2','12-28','👑 Reyes está cerca','Comparte tu lista de deseos: nada de regalos repetidos.','#listas'),
('valentin-1','01-25','💘 San Valentín se acerca','Una lista de deseos ayuda a acertar.','#listas'),
('valentin-2','02-05','💘 San Valentín, la semana que viene','¿Ya sabes qué regalar?','#listas'),
('santjordi-1','04-02','🌹 Sant Jordi, este mes','Un libro y una rosa. Apunta en tu lista cuál te gustaría.','#listas'),
('santjordi-2','04-14','🌹 Sant Jordi, la semana que viene','¿Ya sabes cuál regalar?','#listas'),
('profe-1','05-29','🍎 Regalo para el profe','Haced una lista de ideas con tiempo y que cada uno reserve lo que regala.','#listas'),
('profe-2','06-09','🍎 Fin de curso a la vista','¿Ya está el regalo del profe?','#listas')
on conflict (id) do nothing;

create or replace function public.sg360_push_ok(token text) returns boolean
language sql stable security definer set search_path = '' as $$
  select token is not null and token = (select v->>'t' from public.sg360_push_cfg where k = 'cron')
$$;
create or replace function public.sg360_push_clave(token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin if not public.sg360_push_ok(token) then raise exception 'no autorizado'; end if;
  return (select v from public.sg360_push_cfg where k = 'vapid'); end $$;
create or replace function public.sg360_push_clave_set(token text, v jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin if not public.sg360_push_ok(token) then raise exception 'no autorizado'; end if;
  insert into public.sg360_push_cfg(k,v) values ('vapid', v) on conflict (k) do nothing;
  return (select x.v from public.sg360_push_cfg x where x.k = 'vapid'); end $$;
create or replace function public.sg360_vapid() returns text
language sql stable security definer set search_path = '' as $$ select v->>'pub' from public.sg360_push_cfg where k = 'vapid' $$;
create or replace function public.sg360_push_caducadas(token text, endpoints text[]) returns integer
language plpgsql security definer set search_path = '' as $$
declare k integer;
begin if not public.sg360_push_ok(token) then raise exception 'no autorizado'; end if;
  delete from public.sg360_temp_subs where endpoint = any(endpoints); get diagnostics k = row_count; return k; end $$;

create or replace function public.sg360_sub_ok(sub jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare ep text := sub->>'endpoint'; host text;
begin
  if ep is null or length(ep) > 1000 or ep !~ '^https://[A-Za-z0-9.-]+/' then return false; end if;
  host := lower(substring(ep from '^https://([A-Za-z0-9.-]+)/'));
  if not (host = 'fcm.googleapis.com' or host = 'updates.push.services.mozilla.com' or host like '%.push.services.mozilla.com'
          or host = 'web.push.apple.com' or host like '%.push.apple.com' or host like '%.notify.windows.com') then return false; end if;
  return (sub->'keys'->>'p256dh') ~ '^[A-Za-z0-9_-]{80,100}$' and (sub->'keys'->>'auth') ~ '^[A-Za-z0-9_-]{16,30}$';
end $$;

create or replace function public.sg360_temp(sub jsonb, on_ boolean) returns boolean
language plpgsql security definer set search_path = '' as $$
begin
  if not public.sg360_sub_ok(sub) then raise exception 'suscripcion no valida'; end if;
  if coalesce(on_, false) then
    if not exists (select 1 from public.sg360_temp_subs t where t.endpoint = sub->>'endpoint')
       and (select count(*) from public.sg360_temp_subs) >= 50000 then raise exception 'servidor lleno'; end if;
    insert into public.sg360_temp_subs(endpoint,p256dh,auth) values (sub->>'endpoint', sub->'keys'->>'p256dh', sub->'keys'->>'auth')
    on conflict (endpoint) do update set p256dh = excluded.p256dh, auth = excluded.auth, usado = now();
  else
    delete from public.sg360_temp_subs t where t.endpoint = sub->>'endpoint';
    delete from public.sg360_temporada_env e where e.endpoint = sub->>'endpoint';
  end if;
  return true;
end $$;

create or replace function public.sg360_temp_pendientes()
returns table(endpoint text, p256dh text, auth text, id text, titulo text, cuerpo text, url text)
language sql stable security definer set search_path = '' as $$
  select s.endpoint, s.p256dh, s.auth, t.id, t.titulo, t.cuerpo, t.url
  from public.sg360_temporada t cross join public.sg360_temp_subs s
  where extract(hour from now() at time zone 'Europe/Madrid') = 11
    and t.activo and t.dia = to_char(now() at time zone 'Europe/Madrid','MM-DD')
    and s.usado < now() - interval '3 days'
    and not exists (select 1 from public.sg360_temporada_env x where x.endpoint = s.endpoint and x.enviado > now() - interval '6 days')
  limit 500
$$;

create or replace function public.sg360_push_trabajo(token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare e jsonb;
begin
  if not public.sg360_push_ok(token) then raise exception 'no autorizado'; end if;
  with p as (select * from public.sg360_temp_pendientes()),
  ins as (
    insert into public.sg360_temporada_env(endpoint,id,anio)
    select p.endpoint, p.id, extract(year from now() at time zone 'Europe/Madrid')::int from p
    on conflict do nothing returning endpoint, id)
  select coalesce(jsonb_agg(jsonb_build_object('endpoint', p.endpoint, 'p256dh', p.p256dh, 'auth', p.auth,
    'title', p.titulo, 'body', p.cuerpo, 'url', p.url, 'tag', 'sg360-temp')), '[]'::jsonb)
  into e from ins join p on p.endpoint = ins.endpoint and p.id = ins.id;
  return e;
end $$;

create or replace function public.sg360_push_lanzar() returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform net.http_post(url := 'https://tvfcohlmputcscmqyllw.supabase.co/functions/v1/sg360-push',
    headers := jsonb_build_object('Content-Type','application/json','x-sg360',(select v->>'t' from public.sg360_push_cfg where k = 'cron')),
    body := '{}'::jsonb, timeout_milliseconds := 4000);
end $$;

revoke all on function public.sg360_push_ok(text), public.sg360_push_clave(text), public.sg360_push_clave_set(text,jsonb),
  public.sg360_push_caducadas(text,text[]), public.sg360_temp_pendientes(), public.sg360_push_trabajo(text), public.sg360_push_lanzar(),
  public.sg360_sub_ok(jsonb) from public, anon, authenticated;
revoke all on function public.sg360_vapid(), public.sg360_temp(jsonb,boolean) from public;
grant execute on function public.sg360_vapid(), public.sg360_temp(jsonb,boolean) to anon, authenticated;
grant execute on function public.sg360_push_ok(text), public.sg360_push_clave(text), public.sg360_push_clave_set(text,jsonb),
  public.sg360_push_caducadas(text,text[]), public.sg360_push_trabajo(text) to service_role;

select cron.schedule('sg360-temporada', '*/5 9-10 * * *',
  $c$select public.sg360_push_lanzar() where exists (select 1 from public.sg360_temp_pendientes());$c$);
select cron.schedule('sg360-temporada-limpieza', '27 4 * * *',
  $c$delete from public.sg360_temporada_env where enviado < now() - interval '400 days'; delete from public.sg360_temp_subs where usado < now() - interval '400 days';$c$);
