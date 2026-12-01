-- =============================================================================
-- Horarios (pgTAP) · `npm run db:test`
-- Horario semanal (site_settings.opening_hours) con validación estricta, UNA franja por día
-- (Prompt 19) y quién puede leerlo y cambiarlo. Los días especiales se sacaron del panel y de
-- la web en el Prompt 19 (la tabla queda sin uso hasta que se apruebe borrarla).
-- Corre dentro de una transacción con ROLLBACK: no deja datos.
-- =============================================================================
begin;
create extension if not exists pgtap with schema extensions;

select plan(28);

-- Semana de 9:00 a 23:00 con los días que se pisen en `overrides` ({ "friday": [...] }).
create function pg_temp.week(overrides jsonb default '{}')
returns jsonb
language sql
as $$
  select jsonb_agg(
    jsonb_build_object(
      'day', d,
      'ranges', coalesce(overrides -> d, '[{"open": "09:00", "close": "23:00"}]'::jsonb)
    )
    order by o
  )
  from unnest(array['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'])
    with ordinality as t(d, o);
$$;

-- -----------------------------------------------------------------------------
-- Fixtures (como postgres)
-- -----------------------------------------------------------------------------
insert into auth.users (id, email, aud, role) values
  ('00000000-0000-4000-a000-0000000000a1', 'admin@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-4000-a000-0000000000b2', 'user@test.local',  'authenticated', 'authenticated');
insert into public.profiles (id, full_name, role) values
  ('00000000-0000-4000-a000-0000000000a1', 'Admin de prueba', 'admin');

select ok(private.is_valid_opening_hours((select opening_hours from public.site_settings)),
  'el horario cargado es válido');

-- =============================================================================
-- 1. REGLAS DE LAS FRANJAS (función de validación)
-- =============================================================================
select ok(private.is_valid_opening_hours((select opening_hours from public.site_settings)),
  'el horario cargado es válido');

-- =============================================================================
-- 2. HORARIO SEMANAL (validación)
-- =============================================================================
select ok(private.is_valid_opening_hours(pg_temp.week()), 'válido: todos los días de 9 a 23');
select ok(private.is_valid_opening_hours(pg_temp.week(
  '{"friday": [{"open": "09:00", "close": "15:00"}, {"open": "19:00", "close": "01:00"}]}')),
  'válido: dos franjas, la segunda cierra después de medianoche');
select ok(private.is_valid_opening_hours(pg_temp.week('{"monday": []}')),
  'válido: un día sin franjas (cerrado)');
select ok(private.is_valid_opening_hours(pg_temp.week(
  '{"sunday": [{"open": "20:00", "close": "02:00"}]}')),
  'válido: el domingo cierra a las 2 y el lunes abre a las 9');
select ok(not private.is_valid_opening_hours(pg_temp.week() - 6), 'inválido: faltan días');
select ok(not private.is_valid_opening_hours(
  jsonb_set(pg_temp.week(), '{6,day}', '"monday"')), 'inválido: un día repetido');
select ok(not private.is_valid_opening_hours(
  jsonb_set(pg_temp.week(), '{0,day}', '"lunes"')), 'inválido: un día desconocido');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"friday": [{"open": "08:00", "close": "10:00"}, {"open": "11:00", "close": "13:00"}, {"open": "19:00", "close": "23:00"}]}')),
  'inválido: más de 2 franjas');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"friday": [{"open": "09:00", "close": "15:00"}, {"open": "14:00", "close": "20:00"}]}')),
  'inválido: franjas superpuestas');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"friday": [{"open": "19:00", "close": "23:00"}, {"open": "09:00", "close": "15:00"}]}')),
  'inválido: franjas fuera de orden');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"friday": [{"open": "20:00", "close": "02:00"}, {"open": "03:00", "close": "05:00"}]}')),
  'inválido: la franja que cruza la medianoche no es la última');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"friday": [{"open": "09:00", "close": "09:00"}]}')), 'inválido: abre y cierra a la misma hora');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"friday": [{"open": "9:00", "close": "23:00"}]}')), 'inválido: hora sin formato HH:MM');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"friday": [{"open": "09:00", "close": "23:00", "extra": true}]}')), 'inválido: claves de más');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"monday": [{"open": "19:00", "close": "03:00"}], "tuesday": [{"open": "02:00", "close": "10:00"}]}')),
  'inválido: el lunes a la noche pisa la mañana del martes');
select ok(not private.is_valid_opening_hours(pg_temp.week(
  '{"sunday": [{"open": "20:00", "close": "10:00"}]}')),
  'inválido: el domingo a la noche pisa la mañana del lunes');
select throws_ok($$ update public.site_settings set opening_hours = '[{"day": "monday"}]' $$,
  '23514', null, 'la base rechaza un horario inválido (CHECK)');
select lives_ok($$ update public.site_settings set opening_hours = pg_temp.week('{"monday": []}') $$,
  'la base acepta un horario válido');

-- =============================================================================
-- 3. DÍAS ESPECIALES (reglas de datos, como postgres)

-- =============================================================================
-- 2. UNA FRANJA POR DÍA (Prompt 19)
-- =============================================================================
select ok(private.has_one_range_per_day(pg_temp.week()), 'una franja por día: válido');
select ok(private.has_one_range_per_day(pg_temp.week('{"monday": []}')), 'día cerrado: válido');
select ok(not private.has_one_range_per_day(pg_temp.week(
  '{"friday": [{"open": "09:00", "close": "15:00"}, {"open": "19:00", "close": "23:00"}]}')),
  'dos franjas en un día: inválido');
select throws_ok($$ update public.site_settings set opening_hours = pg_temp.week(
  '{"friday": [{"open": "09:00", "close": "15:00"}, {"open": "19:00", "close": "23:00"}]}') $$,
  '23514', null, 'la base rechaza dos franjas en un día (CHECK)');
select lives_ok($$ update public.site_settings set opening_hours = pg_temp.week(
  '{"saturday": [{"open": "19:00", "close": "02:00"}]}') $$,
  'la base acepta una franja que cierra al día siguiente');

-- =============================================================================
-- 3. QUIÉN LEE Y QUIÉN CAMBIA EL HORARIO
-- =============================================================================
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
select ok((select opening_hours from public.site_settings) is not null, 'anon: lee el horario semanal');

reset role;
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-a000-0000000000b2","role":"authenticated"}', true);
with u as (update public.site_settings set opening_hours = pg_temp.week('{"sunday": []}') returning 1)
select is(count(*)::int, 0, 'no-admin: NO cambia el horario (0 filas)') from u;

reset role;
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-a000-0000000000a1","role":"authenticated"}', true);
select lives_ok($$ update public.site_settings
  set opening_hours = pg_temp.week('{"sunday": []}') where singleton $$,
  'admin: cambia el horario semanal');

select * from finish();
rollback;
