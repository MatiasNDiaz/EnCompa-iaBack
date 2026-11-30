-- =============================================================================
-- Avisos en vivo (pgTAP) · `npm run db:test`
-- public.notify_site_update: solo el admin la ejecuta, valida el scope y deja el aviso en
-- el canal privado site-updates. realtime.messages: anon recibe solo site-updates y nadie
-- puede enviar desde el cliente.
-- Corre dentro de una transacción con ROLLBACK: no deja datos.
-- =============================================================================
begin;
create extension if not exists pgtap with schema extensions;

select plan(12);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-4000-a000-0000000000a1', 'admin@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-4000-a000-0000000000b2', 'user@test.local',  'authenticated', 'authenticated');
insert into public.profiles (id, full_name, role) values
  ('00000000-0000-4000-a000-0000000000a1', 'Admin de prueba', 'admin');

-- Un aviso de otro canal, para comprobar que anon no lo ve.
insert into realtime.messages (topic, extension, event, payload, private)
  values ('otro-canal', 'broadcast', 'x', '{}'::jsonb, true);

-- 1. Estructura y permisos ----------------------------------------------------
select has_function('public', 'notify_site_update', array['text'], 'existe notify_site_update(text)');
select is(
  (select prosecdef from pg_proc where oid = 'public.notify_site_update(text)'::regprocedure),
  true, 'es security definer');
select ok(
  (select proconfig @> array['search_path=""'] from pg_proc
    where oid = 'public.notify_site_update(text)'::regprocedure),
  'tiene search_path vacío');
select ok(not has_function_privilege('anon', 'public.notify_site_update(text)', 'execute'),
  'anon no puede ejecutarla');

-- 2. Usuario logueado que no es admin -------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-a000-0000000000b2","role":"authenticated"}', true);
select throws_ok($$ select public.notify_site_update('menu') $$, '42501', null,
  'un usuario que no es admin no puede avisar');

-- 3. Admin ------------------------------------------------------------------------
reset role;
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-a000-0000000000a1","role":"authenticated"}', true);
select lives_ok($$ select public.notify_site_update('menu') $$, 'el admin avisa un cambio de la carta');
select throws_ok($$ select public.notify_site_update('todo') $$, '22023', null,
  'un scope inválido se rechaza');
select throws_ok($$ select public.notify_site_update(null) $$, '22023', null,
  'un scope vacío se rechaza');

reset role;
select is(
  (select payload ->> 'scope' from realtime.messages
    where topic = 'site-updates' and event = 'site-update' order by inserted_at desc limit 1),
  'menu', 'el aviso queda en el canal site-updates con su scope');

-- 4. Visitante (anon) -------------------------------------------------------------
-- Realtime autoriza al unirse a un canal: fija `realtime.topic` con el nombre del canal y
-- hace un SELECT en realtime.messages con el rol del visitante. Si la política lo deja
-- leer, puede escuchar. Lo simulamos igual.
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
select set_config('realtime.topic', 'site-updates', true);
select ok((select count(*) from realtime.messages) > 0,
  'anon puede escuchar el canal site-updates');
select set_config('realtime.topic', 'otro-canal', true);
select is((select count(*)::int from realtime.messages), 0,
  'anon no puede escuchar otros canales');
select set_config('realtime.topic', 'site-updates', true);
select throws_ok(
  $$ insert into realtime.messages (topic, extension, event, payload, private)
     values ('site-updates', 'broadcast', 'site-update', '{"scope":"menu"}'::jsonb, true) $$,
  '42501', null, 'anon no puede enviar avisos falsos');

select * from finish();
rollback;
