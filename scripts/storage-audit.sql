-- =============================================================================
-- Auditoría de Storage (Prompt 17, H9) · SOLO LECTURA: no borra ni cambia nada.
--
-- Cruza los archivos del bucket site-media con todas las columnas que guardan rutas:
--   1. huérfanos  = archivos en Storage que ninguna fila usa;
--   2. rotas      = filas que apuntan a un archivo que no existe.
-- Los archivos de menos de 1 día se marcan aparte: pueden ser subidas de un formulario
-- que todavía está abierto en el panel (la fila se guarda después).
--
-- Local:  docker exec -i supabase_db_encompania psql -U postgres -d postgres < scripts/storage-audit.sql
-- =============================================================================

with referenced(table_name, column_name, path) as (
  select 'categories', 'image_path', image_path from public.categories
  union all select 'products', 'image_path', image_path from public.products
  union all select 'daily_specials', 'image_path', image_path from public.daily_specials
  union all select 'news_posts', 'media_path', media_path from public.news_posts
  union all select 'news_posts', 'poster_path', poster_path from public.news_posts
  union all select 'gallery_items', 'media_path', media_path from public.gallery_items
  union all select 'gallery_items', 'poster_path', poster_path from public.gallery_items
  union all select 'tour_images', 'image_path', image_path from public.tour_images
  union all select 'trainings', 'cover_image_path', cover_image_path from public.trainings
  union all select 'trainings', 'certificate_image_path', certificate_image_path from public.trainings
  union all select 'training_images', 'image_path', image_path from public.training_images
  union all select 'site_settings', 'logo_path', logo_path from public.site_settings
  union all select 'site_settings', 'hero_media_path', hero_media_path from public.site_settings
  union all select 'site_content', 'image_path', image_path from public.site_content
),
used as (
  select distinct path from referenced where path is not null
),
files as (
  select name as path, created_at, (metadata ->> 'size')::bigint as bytes
  from storage.objects
  where bucket_id = 'site-media'
)
select 'HUÉRFANO' as tipo,
       f.path as archivo,
       case when f.created_at > now() - interval '1 day' then 'reciente (<1 día)' else '' end as nota,
       pg_size_pretty(f.bytes) as tamaño,
       to_char(f.created_at at time zone 'America/Argentina/Cordoba', 'DD/MM/YYYY HH24:MI') as subido
from files f
where not exists (select 1 from used u where u.path = f.path)
union all
select 'FILA ROTA',
       r.path,
       r.table_name || '.' || r.column_name,
       null,
       null
from referenced r
where r.path is not null
  and not exists (select 1 from files f where f.path = r.path)
order by 1, 2;
