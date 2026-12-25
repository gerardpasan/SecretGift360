-- SecretGift360 · Lista de deseos (v20). Tablas sg360_ sin acceso directo: la app solo llama a las funciones.
-- Se ejecuta después de supabase-votacion.sql (usa sg360_h, sg360_sal y sg360_limites).
-- Dos claves por lista, guardadas solo como huella: la del dueño edita y NUNCA recibe reservas
-- (salvo «Ya he abierto los regalos» o «Ver reservas» en la lista de un niño); la de invitado va en el enlace compartido.
-- Las listas no caducan: se conservan de un año a otro hasta que las borra quien las hizo.
create table public.sg360_listas(
  id uuid primary key default gen_random_uuid(),
  dueno_hash text not null unique, inv_hash text not null unique,
  name text not null check(length(name) between 1 and 30),
  title text not null check(length(title) between 1 and 40),
  fecha date not null, pal int not null default 0 check(pal between 0 and 9),
  nino boolean not null default false, -- se elige al crear y no se puede cambiar: solo así se permite «Ver reservas»
  ver boolean not null default false, abierta boolean not null default false,
  created_at timestamptz not null default now(), check(nino or not ver));
create index on public.sg360_listas(created_at);
create table public.sg360_deseos(
  id uuid primary key default gen_random_uuid(),
  lista uuid not null references public.sg360_listas(id) on delete cascade,
  pos bigint generated always as identity,
  name text not null check(length(name) between 1 and 80),
  url text not null default '' check(length(url)<=500 and (url='' or url ~ '^https://[^[:space:]<>"]+$')),
  talla text not null default '' check(length(talla)<=40), nota text not null default '' check(length(nota)<=200),
  top boolean not null default false, cant int not null default 1 check(cant between 1 and 20),
  foto uuid, -- cambia con cada foto, para que el móvil sepa cuál tiene ya
  grupo int check(grupo between 2 and 20), -- regalo a medias: cuántos serán. El dueño no lo recibe
  quitado boolean not null default false); -- el dueño lo quitó, pero estaba reservado: solo lo ve quien lo reservó
create index on public.sg360_deseos(lista,pos);
create table public.sg360_reservas(
  deseo uuid not null references public.sg360_deseos(id) on delete cascade,
  quien text not null, -- huella del identificador que guarda el móvil del invitado
  name text not null check(length(name) between 1 and 30),
  cant int not null default 1 check(cant between 1 and 20), comprado boolean not null default false,
  created_at timestamptz not null default now(), primary key(deseo,quien));
create table public.sg360_fotos(
  deseo uuid primary key references public.sg360_deseos(id) on delete cascade,
  datos bytea not null check(octet_length(datos)<=80000), bytes int not null);
alter table public.sg360_listas enable row level security;
alter table public.sg360_deseos enable row level security;
alter table public.sg360_reservas enable row level security;
alter table public.sg360_fotos enable row level security;
revoke all on public.sg360_listas,public.sg360_deseos,public.sg360_reservas,public.sg360_fotos from anon,authenticated;

-- límite por conexión y día: solo una huella con sal diaria, nunca la IP
create function public.sg360_cupo_lista(p_tipo text,p_max int,p_n int default 1) returns void language plpgsql security definer set search_path='' as $$
declare j json; ip text; x int; begin
 begin j:=nullif(current_setting('request.headers',true),'')::json; exception when others then j:=null; end;
 ip:=coalesce(j->>'cf-connecting-ip',trim(split_part(j->>'x-forwarded-for',',',1)),'?');
 insert into public.sg360_sal(dia) values(current_date) on conflict do nothing;
 insert into public.sg360_limites as l(dia,h,n) select current_date,public.sg360_h(sal||p_tipo||ip),p_n from public.sg360_sal where dia=current_date
  on conflict(dia,h) do update set n=l.n+p_n returning n into x;
 if x>p_max then raise exception 'Hoy se han hecho demasiados cambios desde esta conexión. Prueba mañana.'; end if; end$$;

-- clave de n letras (n<=26) sin caracteres que se confundan
create function public.sg360_clave(n int) returns text language sql volatile set search_path='' as $$
select string_agg(substr('abcdefghjkmnpqrstuvwxyz23456789',1+get_byte(b,(array[0,1,2,3,4,5,9,10,11,12,13,14,15,16,17,18,19,20,21,25,26,27,28,29,30,31])[i])%31,1),'' order by i)
from (select decode(replace(gen_random_uuid()::text||gen_random_uuid()::text,'-',''),'hex') b) k, generate_series(1,n) i$$;

create function public.sg360_fecha_ok(p date) returns date language plpgsql stable set search_path='' as $$
begin if p is null or p<current_date-3660 or p>current_date+1100 then raise exception 'Revisa el día de los regalos.'; end if; return p; end$$;

create function public.sg360_lista_crear(p_name text,p_title text,p_fecha date,p_nino boolean,p_pal int) returns jsonb language plpgsql security definer set search_path='' as $$
declare d text:=public.sg360_clave(24); i text:=public.sg360_clave(20); begin
 if coalesce(trim(p_name),'')='' then raise exception 'Escribe tu nombre.'; end if;
 perform public.sg360_cupo_lista('lista',40);
 if (select count(*) from public.sg360_listas where created_at>now()-interval '1 day')>=3000 then raise exception 'Hoy se han creado demasiadas listas. Prueba mañana.'; end if;
 insert into public.sg360_listas(dueno_hash,inv_hash,name,title,fecha,nino,pal) values(public.sg360_h(d),public.sg360_h(i),left(trim(p_name),30),
  left(coalesce(nullif(trim(p_title),''),'Mi lista de deseos'),40),public.sg360_fecha_ok(p_fecha),coalesce(p_nino,false),greatest(0,least(2,coalesce(p_pal,0))));
 return jsonb_build_object('d',d,'i',i); end$$;

-- lo que ve quien hizo la lista. «res» solo viaja si ha abierto los regalos o si es la lista de un niño con «Ver reservas»
create function public.sg360_lista_mia(p_dueno text,p_rev text) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v public.sg360_listas; o jsonb; r text; ve boolean; begin
 select * into v from public.sg360_listas where dueno_hash=public.sg360_h(p_dueno);
 if v.id is null then raise exception 'Esta lista ya no existe.'; end if;
 ve:=v.abierta or (v.nino and v.ver);
 o:=jsonb_build_object('name',v.name,'title',v.title,'fecha',v.fecha,'pal',v.pal,'nino',v.nino,'ver',v.ver,'abierta',v.abierta,
  'deseos',(select coalesce(jsonb_agg(jsonb_build_object('id',d.id,'name',d.name,'url',d.url,'talla',d.talla,'nota',d.nota,'top',d.top,'cant',d.cant,'foto',d.foto)
    ||case when ve then jsonb_build_object('grupo',d.grupo,'res',(select coalesce(jsonb_agg(jsonb_build_array(name,cant,comprado,false) order by created_at,quien),'[]') from public.sg360_reservas where deseo=d.id)) else '{}' end
    order by d.top desc,d.pos),'[]') from public.sg360_deseos d where d.lista=v.id and not d.quitado));
 r:=md5(o::text); if r=p_rev then return null; end if;
 return o||jsonb_build_object('rev',r); end$$;

-- acciones del dueño. Ninguna respuesta ni error deja ver si algo está reservado
create function public.sg360_lista_host(p_dueno text,p_accion text,p_id uuid,p_datos jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare v public.sg360_listas; n uuid; b bytea; k jsonb; x record; begin
 select * into v from public.sg360_listas where dueno_hash=public.sg360_h(p_dueno) for update;
 if v.id is null then raise exception 'Esta lista ya no existe.'; end if;
 if p_accion='borrar' then delete from public.sg360_listas where id=v.id; return null; end if;
 if p_accion='copiar' then
  if (select count(*) from public.sg360_listas where created_at>now()-interval '1 day')>=3000 then raise exception 'Hoy se han creado demasiadas listas. Prueba mañana.'; end if;
  if (select coalesce(sum(bytes),0) from public.sg360_fotos)>200000000 then raise exception 'Ahora mismo no caben más fotos. Crea una lista nueva.'; end if;
  perform public.sg360_cupo_lista('foto',200,(select count(*) from public.sg360_deseos where lista=v.id and foto is not null)::int);
  k:=public.sg360_lista_crear(v.name,coalesce(p_datos->>'title',v.title),(p_datos->>'fecha')::date,v.nino,v.pal);
  select id into n from public.sg360_listas where dueno_hash=public.sg360_h(k->>'d');
  for x in select d.*,gen_random_uuid() nuevo from public.sg360_deseos d where lista=v.id and not quitado order by pos loop
   insert into public.sg360_deseos(id,lista,name,url,talla,nota,top,cant,foto) values(x.nuevo,n,x.name,x.url,x.talla,x.nota,x.top,x.cant,case when x.foto is null then null else gen_random_uuid() end);
   insert into public.sg360_fotos(deseo,datos,bytes) select x.nuevo,datos,bytes from public.sg360_fotos where deseo=x.id;
  end loop;
  return k; end if;
 perform public.sg360_cupo_lista('cambio',800);
 if p_accion='detalles' then
  if coalesce(trim(p_datos->>'name'),'')='' then raise exception 'Escribe tu nombre.'; end if;
  update public.sg360_listas set name=left(trim(p_datos->>'name'),30),title=left(coalesce(nullif(trim(p_datos->>'title'),''),'Mi lista de deseos'),40),
   fecha=public.sg360_fecha_ok((p_datos->>'fecha')::date),pal=greatest(0,least(2,coalesce((p_datos->>'pal')::int,0))) where id=v.id;
  return null;
 elsif p_accion='ver' then
  if not v.nino then raise exception 'Solo se puede en la lista de un niño.'; end if;
  update public.sg360_listas set ver=not ver where id=v.id; return null;
 elsif p_accion='abrir' then
  if v.fecha>current_date then raise exception 'Podrás hacerlo el día de los regalos.'; end if;
  update public.sg360_listas set abierta=true where id=v.id; return null;
 end if;
 if v.abierta then raise exception 'Ya has abierto los regalos. Copia la lista para hacer otra.'; end if;
 if p_accion='deseo' then
  if coalesce(trim(p_datos->>'name'),'')='' then raise exception 'Escribe qué te gustaría.'; end if;
  if coalesce(p_datos->>'url','')<>'' and (length(p_datos->>'url')>500 or p_datos->>'url' !~ '^https://[^[:space:]<>"]+$') then raise exception 'El enlace tiene que empezar por https:// y no llevar espacios.'; end if;
  if p_id is null then
   if (select count(*) from public.sg360_deseos where lista=v.id and not quitado)>=100 then raise exception 'Caben 100 deseos como mucho. Quita alguno.'; end if;
   insert into public.sg360_deseos(lista,name) values(v.id,left(trim(p_datos->>'name'),80)) returning id into n;
  else select id into n from public.sg360_deseos where id=p_id and lista=v.id and not quitado;
   if n is null then raise exception 'Ese deseo ya no está en la lista.'; end if; end if;
  update public.sg360_deseos set name=left(trim(p_datos->>'name'),80),url=coalesce(p_datos->>'url',''),talla=left(trim(coalesce(p_datos->>'talla','')),40),nota=left(trim(coalesce(p_datos->>'nota','')),200),
   top=coalesce((p_datos->>'top')::boolean,false),cant=greatest(1,least(20,coalesce((p_datos->>'cant')::int,1))) where id=n;
  return to_jsonb(n);
 elsif p_accion='quitar' then
  delete from public.sg360_fotos where deseo in(select id from public.sg360_deseos where id=p_id and lista=v.id);
  update public.sg360_deseos set quitado=true,foto=null where id=p_id and lista=v.id;
  delete from public.sg360_deseos d where d.id=p_id and d.lista=v.id and not exists(select 1 from public.sg360_reservas where deseo=d.id);
 elsif p_accion='foto' then
  select id into n from public.sg360_deseos where id=p_id and lista=v.id and not quitado;
  if n is null then raise exception 'Ese deseo ya no está en la lista.'; end if;
  delete from public.sg360_fotos where deseo=n;
  if p_datos->>'b64' is null then update public.sg360_deseos set foto=null where id=n; return null; end if;
  if length(p_datos->>'b64')>108000 then raise exception 'La foto pesa demasiado.'; end if;
  begin b:=decode(p_datos->>'b64','base64'); exception when others then b:=''; end;
  -- solo JPEG: empieza por FF D8 FF
  if octet_length(b)<100 or substr(b,1,3)<>'\xffd8ff'::bytea or octet_length(b)>80000 then raise exception 'Esa foto no vale. Prueba con otra.'; end if;
  perform public.sg360_cupo_lista('foto',200);
  if (select count(*) from public.sg360_fotos f join public.sg360_deseos d on d.id=f.deseo where d.lista=v.id)>=40 then raise exception 'Caben 40 fotos por lista. Quita alguna.'; end if;
  if (select coalesce(sum(bytes),0) from public.sg360_fotos)>200000000 then raise exception 'Ahora mismo no caben más fotos. El deseo se guarda sin ella.'; end if;
  insert into public.sg360_fotos values(n,b,octet_length(b)); update public.sg360_deseos set foto=gen_random_uuid() where id=n;
 else raise exception 'Acción desconocida.'; end if;
 return null; end$$;

-- lo que ven quienes regalan. Un deseo quitado solo le sale a quien lo había reservado
create function public.sg360_lista_ver(p_inv text,p_token text,p_rev text) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v public.sg360_listas; o jsonb; r text; q text; begin
 select * into v from public.sg360_listas where inv_hash=public.sg360_h(p_inv);
 if v.id is null then raise exception 'Esta lista ya no existe. Quien la hizo la ha borrado.'; end if;
 q:=case when length(p_token)=32 then public.sg360_h(v.id||p_token) else '' end;
 o:=jsonb_build_object('name',v.name,'title',v.title,'fecha',v.fecha,'pal',v.pal,'nino',v.nino,'abierta',v.abierta,
  'deseos',(select coalesce(jsonb_agg(jsonb_build_object('id',d.id,'name',d.name,'url',d.url,'talla',d.talla,'nota',d.nota,'top',d.top,'cant',d.cant,'foto',d.foto,'grupo',d.grupo,'quitado',d.quitado,
    'res',(select coalesce(jsonb_agg(jsonb_build_array(name,cant,comprado,quien=q) order by created_at,quien),'[]') from public.sg360_reservas where deseo=d.id and (not d.quitado or quien=q)))
    order by d.top desc,d.pos),'[]') from public.sg360_deseos d where d.lista=v.id and (not d.quitado or exists(select 1 from public.sg360_reservas where deseo=d.id and quien=q))));
 r:=md5(o::text); if r=p_rev then return null; end if;
 return o||jsonb_build_object('rev',r); end$$;

-- acciones de quien regala: reservar (p_n = cuántos), grupo (p_n = cuántos serán), unir, comprado (cambia sí/no), anular. Solo sobre lo suyo
create function public.sg360_lista_reserva(p_inv text,p_token text,p_accion text,p_id uuid,p_name text,p_n int) returns void language plpgsql security definer set search_path='' as $$
declare v public.sg360_listas; d public.sg360_deseos; q text; ya int; mia public.sg360_reservas; begin
 select * into v from public.sg360_listas where inv_hash=public.sg360_h(p_inv) for share;
 if v.id is null then raise exception 'Esta lista ya no existe. Quien la hizo la ha borrado.'; end if;
 if p_token is null or p_token !~ '^[0-9a-f]{32}$' then raise exception 'Vuelve a entrar con tu nombre.'; end if;
 q:=public.sg360_h(v.id||p_token);
 select * into d from public.sg360_deseos where id=p_id and lista=v.id for update; -- en fila: dos personas no pueden reservar lo mismo a la vez
 if d.id is null then raise exception 'Ese deseo ya no está en la lista.'; end if;
 perform public.sg360_cupo_lista('reserva',500);
 select * into mia from public.sg360_reservas where deseo=d.id and quien=q;
 if p_accion='anular' then
  delete from public.sg360_reservas where deseo=d.id and quien=q;
  if not exists(select 1 from public.sg360_reservas where deseo=d.id) then
   if d.quitado then delete from public.sg360_deseos where id=d.id; else update public.sg360_deseos set grupo=null where id=d.id; end if; end if;
  return; end if;
 if p_accion='comprado' then
  if mia.deseo is null then raise exception 'Primero resérvalo.'; end if;
  if d.grupo is null then update public.sg360_reservas set comprado=not comprado where deseo=d.id and quien=q;
  else update public.sg360_reservas set comprado=not mia.comprado where deseo=d.id; end if; -- a medias: se compra una vez para todo el grupo
  return; end if;
 if v.abierta then raise exception 'Los regalos ya están abiertos.'; end if;
 if d.quitado then raise exception 'Ese deseo ya no está en la lista.'; end if;
 if coalesce(trim(p_name),'')='' then raise exception 'Escribe tu nombre.'; end if;
 if mia.deseo is not null then raise exception 'Ya lo tienes reservado.'; end if;
 select coalesce(sum(cant),0) into ya from public.sg360_reservas where deseo=d.id;
 if p_accion='reservar' then
  if d.grupo is not null then raise exception 'Lo están regalando a medias. Puedes apuntarte.'; end if;
  if p_n is null or p_n<1 or ya+p_n>d.cant then raise exception 'Se te han adelantado: ya no quedan tantos.'; end if;
  insert into public.sg360_reservas(deseo,quien,name,cant) values(d.id,q,left(trim(p_name),30),p_n);
 elsif p_accion='grupo' then
  if ya>0 or d.grupo is not null then raise exception 'Se te han adelantado: ya está reservado.'; end if;
  if p_n is null or p_n not between 2 and 20 then raise exception 'Elige cuántos seréis.'; end if;
  update public.sg360_deseos set grupo=p_n where id=d.id;
  insert into public.sg360_reservas(deseo,quien,name) values(d.id,q,left(trim(p_name),30));
 elsif p_accion='unir' then
  if d.grupo is null then raise exception 'Ese grupo ya no existe.'; end if;
  if ya>=d.grupo then raise exception 'El grupo ya está completo.'; end if;
  insert into public.sg360_reservas(deseo,quien,name,comprado) values(d.id,q,left(trim(p_name),30),exists(select 1 from public.sg360_reservas where deseo=d.id and comprado));
 else raise exception 'Acción desconocida.'; end if; end$$;

-- fotos: con cualquiera de las dos claves, de diez en diez y solo de esa lista
create function public.sg360_lista_fotos(p_clave text,p_ids uuid[]) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare l uuid; begin
 select id into l from public.sg360_listas where inv_hash=public.sg360_h(p_clave) or dueno_hash=public.sg360_h(p_clave);
 if l is null then raise exception 'Esta lista ya no existe.'; end if;
 return (select coalesce(jsonb_object_agg(d.foto,translate(encode(f.datos,'base64'),E'\n','')),'{}') from (select unnest(p_ids[1:10]) i) q
  join public.sg360_deseos d on d.id=q.i and d.lista=l and not d.quitado join public.sg360_fotos f on f.deseo=d.id); end$$;

do $$declare f text; begin
 foreach f in array array['sg360_cupo_lista(text,int,int)','sg360_clave(int)','sg360_fecha_ok(date)'] loop execute 'revoke execute on function public.'||f||' from public,anon,authenticated'; end loop;
 foreach f in array array['sg360_lista_crear(text,text,date,boolean,int)','sg360_lista_mia(text,text)','sg360_lista_host(text,text,uuid,jsonb)','sg360_lista_ver(text,text,text)','sg360_lista_reserva(text,text,text,uuid,text,int)','sg360_lista_fotos(text,uuid[])'] loop
  execute 'revoke execute on function public.'||f||' from public'; execute 'grant execute on function public.'||f||' to anon,authenticated'; end loop; end$$;
