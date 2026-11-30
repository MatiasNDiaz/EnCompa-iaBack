-- =============================================================================
-- Auditoría H8 (pgTAP) · `npm run db:test`
-- Una sola política de lectura (SELECT) por rol en cada tabla de public, y la misma
-- visibilidad de siempre: anon ve lo publicado; el admin ve todo.
-- Corre dentro de una transacción con ROLLBACK: no deja datos.
-- =============================================================================
begin;
create extension if not exists pgtap with schema extensions;

select plan(6);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-4000-a000-0000000000a1', 'admin@test.local', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, role) values
  ('00000000-0000-4000-a000-0000000000a1', 'Admin de prueba', 'admin');

-- Una novedad oculta y una publicada (fixtures).
insert into public.news_posts (title, slug, description, media_type, media_path, is_published)
values
  ('Oculta H8', 'oculta-h8', 'Texto.', 'image', 'news/oculta-h8.webp', false),
  ('Publicada H8', 'publicada-h8', 'Texto.', 'image', 'news/publicada-h8.webp', true);

-- Total real de productos (como postgres), para comparar con lo que ve el admin.
update public.products set is_available = false where slug = 'americano';
create temporary table _total_products on commit drop as
  select count(*)::int as n from public.products;
grant select on _total_products to authenticated;

select is(
  (select count(*)::int from (
     select tablename, r from pg_policies, unnest(roles) as r
     where schemaname = 'public' and cmd = 'SELECT' and r = 'anon'
     group by 1, 2 having count(*) > 1) x),
  0, 'anon: una sola política de lectura por tabla');
select is(
  (select count(*)::int from (
     select tablename, r from pg_policies, unnest(roles) as r
     where schemaname = 'public' and cmd = 'SELECT' and r = 'authenticated'
     group by 1, 2 having count(*) > 1) x),
  0, 'authenticated: una sola política de lectura por tabla');

set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
select is((select count(*)::int from public.news_posts where slug = 'oculta-h8'), 0,
  'anon no ve una novedad oculta');
select is((select count(*)::int from public.news_posts where slug = 'publicada-h8'), 1,
  'anon ve una novedad publicada');

reset role;
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-a000-0000000000a1","role":"authenticated"}', true);
select is((select count(*)::int from public.news_posts where slug in ('oculta-h8', 'publicada-h8')), 2,
  'el admin ve las dos');
select is((select count(*)::int from public.products), (select n from _total_products),
  'el admin ve todos los productos, también los ocultos');

select * from finish();
rollback;
