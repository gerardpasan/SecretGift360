-- SecretGift360 · Votación en directo. Tablas sg360_ sin acceso directo:
-- la app solo llama a las funciones, y cada una comprueba el código y la clave.
-- Se guardan nombres, regalo hecho por cada uno y notas (nunca teléfonos ni quién regala a quién hasta el podio).
-- Se vota por regalo (pos, orden al azar), sin decir de quién es; el voto al regalo propio lo descarta la app. Se borra a los 30 días.
create table public.sg360_votaciones(
  id uuid primary key default gen_random_uuid(),
  code text not null unique, host_hash text not null,
  title text not null check(length(title)<=60), pal int not null default 0,
  state text not null default 'sala' check(state in('sala','voto','podio','fin')),
  step int not null default 0, result jsonb,
  abierta boolean not null default true, -- participación abierta: se puede entrar y cambiar el regalo propio
  created_at timestamptz not null default now());
create index on public.sg360_votaciones(created_at);
create table public.sg360_votantes(
  vot uuid not null references public.sg360_votaciones(id) on delete cascade,
  idx int not null, name text not null check(length(name) between 1 and 30), token_hash text,
  gift text not null default '' check(length(gift)<=60), pos int,
  libre boolean not null default false, -- quien organiza le deja entrar aunque la participación esté cerrada
  primary key(vot,idx), constraint sg360_votantes_pos unique(vot,pos));
create table public.sg360_votos(
  vot uuid not null, voter int not null, gift int not null,
  score int not null check(score between 0 and 10), -- 0: lo hice yo o prefiero no votar
  primary key(vot,voter,gift),
  foreign key(vot,voter) references public.sg360_votantes(vot,idx) on delete cascade,
  constraint sg360_votos_gift foreign key(vot,gift) references public.sg360_votantes(vot,pos) on delete cascade);
create index on public.sg360_votos(vot,gift);
alter table public.sg360_votaciones enable row level security;
alter table public.sg360_votantes enable row level security;
alter table public.sg360_votos enable row level security;
revoke all on public.sg360_votaciones,public.sg360_votantes,public.sg360_votos from anon,authenticated;

create function public.sg360_h(t text) returns text language sql immutable set search_path='' as
$$select encode(sha256(convert_to(coalesce(t,''),'UTF8')),'hex')$$;

-- límite de creación por conexión: solo una huella con sal diaria, nunca la IP; se borra al día siguiente
create table public.sg360_sal(dia date primary key, sal text not null default gen_random_uuid()::text);
create table public.sg360_limites(dia date not null, h text not null, n int not null default 1, primary key(dia,h));
alter table public.sg360_sal enable row level security;
alter table public.sg360_limites enable row level security;
revoke all on public.sg360_sal,public.sg360_limites from anon,authenticated;
create function public.sg360_cupo() returns void language plpgsql security definer set search_path='' as $$
declare j json; ip text; x int; begin
 begin j:=nullif(current_setting('request.headers',true),'')::json; exception when others then j:=null; end;
 ip:=coalesce(j->>'cf-connecting-ip',trim(split_part(j->>'x-forwarded-for',',',1)),'?');
 insert into public.sg360_sal(dia) values(current_date) on conflict do nothing;
 insert into public.sg360_limites as l(dia,h) select current_date,public.sg360_h(sal||ip) from public.sg360_sal where dia=current_date
  on conflict(dia,h) do update set n=l.n+1 returning n into x;
 if x>30 then raise exception 'Has abierto demasiadas votaciones hoy. Prueba mañana.'; end if; end$$;
revoke execute on function public.sg360_cupo() from public,anon,authenticated;

create function public.sg360_crear(p_title text,p_pal int,p_names text[]) returns jsonb language plpgsql security definer set search_path='' as $$
declare c text; h text:=replace(gen_random_uuid()::text,'-',''); v uuid; b bytea; begin
 if coalesce(cardinality(p_names),0) not between 3 and 60 then raise exception 'Hacen falta entre 3 y 60 personas.'; end if;
 if (select count(*) from public.sg360_votaciones where created_at>now()-interval '1 day')>=2000 then raise exception 'Hoy se han abierto demasiadas votaciones. Prueba mañana.'; end if;
 perform public.sg360_cupo();
 loop b:=decode(replace(gen_random_uuid()::text||gen_random_uuid()::text,'-',''),'hex');
  select string_agg(substr('abcdefghjkmnpqrstuvwxyz23456789',1+get_byte(b,i)%31,1),'') into c from unnest(array[0,1,2,3,4,5,10,11]) i;
  exit when not exists(select 1 from public.sg360_votaciones where code=c); end loop;
 insert into public.sg360_votaciones(code,host_hash,title,pal) values(c,public.sg360_h(h),left(coalesce(nullif(trim(p_title),''),'Amigo invisible'),60),greatest(0,least(9,coalesce(p_pal,0)))) returning id into v;
 insert into public.sg360_votantes(vot,idx,name) select v,(o-1)::int,trim(n) from unnest(p_names) with ordinality t(n,o);
 return jsonb_build_object('code',c,'host',h); end$$;

create function public.sg360_entrar(p_code text,p_idx int) returns text language plpgsql security definer set search_path='' as $$
declare v public.sg360_votaciones; t text:=replace(gen_random_uuid()::text,'-',''); begin
 select * into v from public.sg360_votaciones where code=p_code;
 if v.id is null then raise exception 'Esta votación ya no existe.'; end if;
 if v.state not in('sala','voto') and not v.abierta then raise exception 'La votación ya está cerrada.'; end if;
 if exists(select 1 from public.sg360_votantes where vot=v.id and idx=p_idx and token_hash is null and not libre) and not v.abierta then raise exception 'La participación está cerrada. Pide a quien organiza que te deje entrar.'; end if;
 update public.sg360_votantes set token_hash=public.sg360_h(t),libre=false where vot=v.id and idx=p_idx and token_hash is null;
 if not found then raise exception 'Ese nombre ya ha entrado desde otro móvil. Si eres tú, pide a quien organiza que lo libere.'; end if;
 return t; end$$;

-- p_rev evita reenviar lo que el móvil ya tiene
create function public.sg360_ver(p_code text,p_token text,p_rev text) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v public.sg360_votaciones; m public.sg360_votantes; o jsonb; r text; begin
 select * into v from public.sg360_votaciones where code=p_code;
 if v.id is null then raise exception 'Esta votación ya no existe. Se borran a los 30 días.'; end if;
 if p_token<>'' then select * into m from public.sg360_votantes where vot=v.id and token_hash=public.sg360_h(p_token); end if;
 o:=jsonb_build_object('title',v.title,'pal',v.pal,'state',v.state,'step',v.step,'abierta',v.abierta,'result',v.result,'me',m.idx,'gift',m.gift,'own',case when m.pos<=v.step then m.pos end,
  'people',(select jsonb_agg(jsonb_build_array(name,token_hash is not null,gift<>'',libre) order by idx) from public.sg360_votantes where vot=v.id),
  'total',(select count(pos) from public.sg360_votantes where vot=v.id),
  'gifts',case when v.state='voto' then (select jsonb_agg(gift order by pos) from public.sg360_votantes where vot=v.id and pos<=v.step) end,
  'mine',(select coalesce(jsonb_object_agg(gift,score),'{}') from public.sg360_votos where vot=v.id and voter=m.idx),
  'done',case when v.state='voto' then (select count(*) from public.sg360_votos where vot=v.id and gift=v.step) else 0 end);
 r:=md5(o::text); if r=p_rev then return null; end if;
 return o||jsonb_build_object('rev',r); end$$;

-- cada uno escribe el regalo que HA HECHO; nadie más lo ve hasta el podio
create function public.sg360_regalo(p_code text,p_token text,p_text text) returns void language plpgsql security definer set search_path='' as $$
declare v public.sg360_votaciones; begin
 select * into v from public.sg360_votaciones where code=p_code for share;
 if v.id is null or not v.abierta then raise exception 'La participación está cerrada. Pide a quien organiza que la reabra.'; end if;
 if coalesce(trim(p_text),'')='' then raise exception 'Escribe qué has regalado.'; end if;
 update public.sg360_votantes set gift=left(trim(p_text),60) where vot=v.id and token_hash=public.sg360_h(p_token);
 if not found then raise exception 'Vuelve a entrar con tu nombre.'; end if; end$$;

create function public.sg360_votar(p_code text,p_token text,p_gift int,p_score int) returns void language plpgsql security definer set search_path='' as $$
declare v public.sg360_votaciones; m int; begin
 select * into v from public.sg360_votaciones where code=p_code for share;
 select idx into m from public.sg360_votantes where vot=v.id and token_hash=public.sg360_h(p_token);
 if m is null then raise exception 'Vuelve a entrar con tu nombre.'; end if;
 if v.state<>'voto' then raise exception 'La votación está cerrada.'; end if;
 if v.abierta then raise exception 'La votación está en pausa.'; end if;
 if p_gift is null or p_gift<0 or p_gift>v.step then raise exception 'Ese regalo todavía no ha salido.'; end if;
 if p_score is null or p_score not between 0 and 10 then raise exception 'La nota va del 1 al 10.'; end if;
 insert into public.sg360_votos values(v.id,m,p_gift,p_score) on conflict(vot,voter,gift) do update set score=excluded.score; end$$;

-- acciones de quien organiza: regalo (p_n = persona, p_datos = [texto]), cerrar y reabrir la participación (conserva las notas; tras el podio, p_n=1 reabre también las notas), empezar, siguiente (p_n = regalo actual), votos, publicar, liberar (p_n = persona: suelta el nombre y le deja entrar), borrar
create function public.sg360_host(p_host text,p_accion text,p_n int,p_datos jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare v public.sg360_votaciones; n int; begin
 select * into v from public.sg360_votaciones where host_hash=public.sg360_h(p_host) for update;
 if v.id is null then raise exception 'Esta votación ya no existe. Se borran a los 30 días.'; end if;
 select count(pos) into n from public.sg360_votantes where vot=v.id;
 if p_accion='empezar' then
  if v.state='sala' then
   if (select count(*) from public.sg360_votantes where vot=v.id and gift<>'')<2 then raise exception 'Hacen falta al menos 2 regalos apuntados.'; end if;
   update public.sg360_votantes x set pos=q.p from (select idx,(row_number() over(order by gen_random_uuid())-1)::int p from public.sg360_votantes where vot=v.id and gift<>'') q where x.vot=v.id and x.idx=q.idx;
   update public.sg360_votaciones set state='voto',step=0,abierta=false where id=v.id; end if;
 elsif p_accion='reabrir' then
  update public.sg360_votaciones set abierta=true,result=null,state=case when state in('sala','voto') then state when p_n=1 then 'voto' else 'podio' end where id=v.id;
 elsif p_accion='cerrar' then
  if (select count(*) from public.sg360_votantes where vot=v.id and gift<>'')<2 then raise exception 'Hacen falta al menos 2 regalos apuntados.'; end if;
  -- con la votación en marcha, los regalos nuevos se barajan con los que aún no han salido
  if v.state<>'sala' and v.abierta then
   update public.sg360_votantes set pos=null where vot=v.id and pos>v.step;
   update public.sg360_votantes x set pos=q.p from (select idx,(v.step+row_number() over(order by gen_random_uuid()))::int p from public.sg360_votantes where vot=v.id and gift<>'' and pos is null) q where x.vot=v.id and x.idx=q.idx;
  end if;
  update public.sg360_votaciones set abierta=false where id=v.id;
 elsif p_accion='regalo' then
  if not v.abierta then raise exception 'La participación está cerrada. Reábrela para cambiar un regalo.'; end if;
  if coalesce(trim(p_datos->>0),'')='' then raise exception 'Escribe el regalo.'; end if;
  update public.sg360_votantes set gift=left(trim(p_datos->>0),60) where vot=v.id and idx=p_n;
 elsif p_accion='siguiente' then update public.sg360_votaciones set step=step+1 where id=v.id and state='voto' and not abierta and step=p_n and step<n-1;
 elsif p_accion='votos' then
  if v.state='sala' then raise exception 'La votación no ha empezado.'; end if;
  if v.abierta then raise exception 'Cierra antes la participación.'; end if;
  -- pedir los votos cierra la votación: nadie, tampoco quien organiza, puede mirar antes
  if v.state='voto' then update public.sg360_votaciones set state='podio' where id=v.id; end if;
  return jsonb_build_object('votos',(select coalesce(jsonb_agg(jsonb_build_array(voter,gift,score)),'[]') from public.sg360_votos where vot=v.id),
   'regalos',(select jsonb_agg(jsonb_build_array(pos,idx,gift) order by pos) from public.sg360_votantes where vot=v.id and pos is not null));
 elsif p_accion='publicar' then
  if v.state in('sala','voto') or v.abierta then raise exception 'Primero hay que cerrar la votación.'; end if;
  if pg_column_size(p_datos)>20000 then raise exception 'Demasiados datos.'; end if;
  if jsonb_typeof(p_datos->'list') is distinct from 'array' or jsonb_typeof(p_datos->'puestos') is distinct from 'array' or exists(
   select 1 from jsonb_array_elements(p_datos->'list') e where jsonb_typeof(e->'p') is distinct from 'number' or coalesce(jsonb_typeof(e->'a'),'null') not in('number','null')
    or length(coalesce(e->>'t',''))>60 or length(coalesce(e->>'g',''))>30 or length(coalesce(e->>'r',''))>30) or exists(
   select 1 from jsonb_array_elements(p_datos->'puestos') e where jsonb_typeof(e)<>'number') then raise exception 'Resultado no válido.'; end if;
  update public.sg360_votaciones set state=case when p_n=1 then 'fin' else 'podio' end,result=p_datos where id=v.id and state<>'fin';
 elsif p_accion='liberar' then
  if v.state not in('sala','voto') and not v.abierta then raise exception 'La votación ya está cerrada.'; end if;
  delete from public.sg360_votos where vot=v.id and voter=p_n; update public.sg360_votantes set token_hash=null,libre=true where vot=v.id and idx=p_n;
 elsif p_accion='borrar' then delete from public.sg360_votaciones where id=v.id;
 else raise exception 'Acción desconocida.'; end if;
 return null; end$$;

revoke execute on function public.sg360_h(text) from public,anon,authenticated;
do $$declare f text; begin foreach f in array array['sg360_crear(text,int,text[])','sg360_entrar(text,int)','sg360_regalo(text,text,text)','sg360_ver(text,text,text)','sg360_votar(text,text,int,int)','sg360_host(text,text,int,jsonb)'] loop
 execute 'revoke execute on function public.'||f||' from public'; execute 'grant execute on function public.'||f||' to anon,authenticated'; end loop; end$$;

-- limpieza diaria (pg_cron)
select cron.schedule('sg360-limpieza','17 4 * * *',$$delete from public.sg360_votaciones where created_at<now()-interval '30 days'; delete from public.sg360_limites where dia<current_date; delete from public.sg360_sal where dia<current_date$$);

-- ---------- Modalidad «Robar el regalo»: sala con turnos sorteados ----------
-- Se guardan nombres y orden de turnos (nunca teléfonos ni regalos). Se borra a los 30 días.
create table public.sg360_robos(
  id uuid primary key default gen_random_uuid(),
  code text not null unique, host_hash text not null,
  title text not null check(length(title)<=60), pal int not null default 0,
  state text not null default 'sala' check(state in('sala','turnos')),
  orden int[] not null default '{}',
  created_at timestamptz not null default now());
create index on public.sg360_robos(created_at);
create table public.sg360_robos_gente(
  sala uuid not null references public.sg360_robos(id) on delete cascade,
  idx int not null, name text not null check(length(name) between 1 and 30), token_hash text,
  falta boolean not null default false, primary key(sala,idx));
alter table public.sg360_robos enable row level security;
alter table public.sg360_robos_gente enable row level security;
revoke all on public.sg360_robos,public.sg360_robos_gente from anon,authenticated;

create function public.sg360_robo_crear(p_title text,p_pal int,p_names text[]) returns jsonb language plpgsql security definer set search_path='' as $$
declare c text; h text:=replace(gen_random_uuid()::text,'-',''); v uuid; b bytea; begin
 if coalesce(cardinality(p_names),0) not between 3 and 60 then raise exception 'Hacen falta entre 3 y 60 personas.'; end if;
 if (select count(*) from public.sg360_robos where created_at>now()-interval '1 day')>=2000 then raise exception 'Hoy se han abierto demasiadas salas. Prueba mañana.'; end if;
 perform public.sg360_cupo();
 loop b:=decode(replace(gen_random_uuid()::text||gen_random_uuid()::text,'-',''),'hex');
  select string_agg(substr('abcdefghjkmnpqrstuvwxyz23456789',1+get_byte(b,i)%31,1),'') into c from unnest(array[0,1,2,3,4,5,10,11]) i;
  exit when not exists(select 1 from public.sg360_robos where code=c); end loop;
 insert into public.sg360_robos(code,host_hash,title,pal) values(c,public.sg360_h(h),left(coalesce(nullif(trim(p_title),''),'Robar el regalo'),60),greatest(0,least(9,coalesce(p_pal,0)))) returning id into v;
 insert into public.sg360_robos_gente(sala,idx,name) select v,(o-1)::int,trim(n) from unnest(p_names) with ordinality t(n,o);
 return jsonb_build_object('code',c,'host',h); end$$;

create function public.sg360_robo_entrar(p_code text,p_idx int) returns text language plpgsql security definer set search_path='' as $$
declare v public.sg360_robos; t text:=replace(gen_random_uuid()::text,'-',''); begin
 select * into v from public.sg360_robos where code=p_code;
 if v.id is null then raise exception 'Esta sala ya no existe.'; end if;
 update public.sg360_robos_gente set token_hash=public.sg360_h(t) where sala=v.id and idx=p_idx and token_hash is null and not falta;
 if not found then raise exception 'Ese nombre no está libre. Si eres tú, pide a quien organiza que lo libere.'; end if;
 return t; end$$;

create function public.sg360_robo_ver(p_code text,p_token text,p_rev text) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v public.sg360_robos; o jsonb; r text; begin
 select * into v from public.sg360_robos where code=p_code;
 if v.id is null then raise exception 'Esta sala ya no existe. Se borran a los 30 días.'; end if;
 o:=jsonb_build_object('title',v.title,'pal',v.pal,'state',v.state,'orden',to_jsonb(v.orden),
  'me',case when p_token<>'' then (select idx from public.sg360_robos_gente where sala=v.id and token_hash=public.sg360_h(p_token)) end,
  'people',(select jsonb_agg(jsonb_build_array(name,token_hash is not null,falta) order by idx) from public.sg360_robos_gente where sala=v.id));
 r:=md5(o::text); if r=p_rev then return null; end if;
 return o||jsonb_build_object('rev',r); end$$;

-- acciones de quien organiza: falta (p_n: marca o desmarca que no ha venido), liberar (p_n), lanzar, reabrir, borrar
create function public.sg360_robo_host(p_host text,p_accion text,p_n int) returns jsonb language plpgsql security definer set search_path='' as $$
declare v public.sg360_robos; begin
 select * into v from public.sg360_robos where host_hash=public.sg360_h(p_host) for update;
 if v.id is null then raise exception 'Esta sala ya no existe. Se borran a los 30 días.'; end if;
 if p_accion='borrar' then delete from public.sg360_robos where id=v.id; return null; end if;
 if p_accion='reabrir' then update public.sg360_robos set state='sala',orden='{}' where id=v.id; return null; end if;
 if p_accion='liberar' then update public.sg360_robos_gente set token_hash=null where sala=v.id and idx=p_n;
 elsif p_accion='falta' then
  if v.state<>'sala' then raise exception 'Los turnos ya están repartidos. Reabre la sala para cambiar quién juega.'; end if;
  update public.sg360_robos_gente set falta=not falta,token_hash=null where sala=v.id and idx=p_n;
 elsif p_accion='lanzar' then
  if v.state<>'sala' then raise exception 'Los turnos ya están repartidos.'; end if;
  if (select count(*) from public.sg360_robos_gente where sala=v.id and not falta)<3 then raise exception 'Hacen falta al menos 3 personas.'; end if;
  update public.sg360_robos set state='turnos',orden=(select array_agg(idx order by gen_random_uuid()) from public.sg360_robos_gente where sala=v.id and not falta) where id=v.id;
 else raise exception 'Acción desconocida.'; end if;
 return null; end$$;
do $$declare f text; begin foreach f in array array['sg360_robo_crear(text,int,text[])','sg360_robo_entrar(text,int)','sg360_robo_ver(text,text,text)','sg360_robo_host(text,text,int)'] loop
 execute 'revoke execute on function public.'||f||' from public'; execute 'grant execute on function public.'||f||' to anon,authenticated'; end loop; end$$;

select cron.schedule('sg360-robos-limpieza','19 4 * * *',$$delete from public.sg360_robos where created_at<now()-interval '30 days'$$);
