-- =============================================================================
-- Auditoría H8 (Prompt 17): una sola política de lectura por rol.
--
-- Antes, cada tabla tenía dos políticas SELECT permisivas que valían para `authenticated`
-- ("lectura pública de publicados" + "admin lee todo"). Postgres evalúa las dos en cada
-- consulta y el advisor de rendimiento de Supabase lo marca (multiple_permissive_policies).
--
-- Ahora, por tabla:
--   - anon:          lo publicado (la misma condición de siempre);
--   - authenticated: lo publicado, o todo si es admin.
-- El resultado es el mismo para cada rol; solo cambia cómo se evalúa. `private.is_admin()`
-- va dentro de (select …) para que se calcule una vez por consulta.
-- =============================================================================

-- categories ------------------------------------------------------------------------
drop policy "categories: lectura pública de activas" on public.categories;
drop policy "categories: admin lee todo" on public.categories;
create policy "categories: anon lee las visibles"
  on public.categories for select to anon
  using (private.is_category_visible(id));
create policy "categories: lectura de visibles, o todo si es admin"
  on public.categories for select to authenticated
  using ((select private.is_admin()) or private.is_category_visible(id));

-- products --------------------------------------------------------------------------
drop policy "products: lectura pública de disponibles en categorías visibles" on public.products;
drop policy "products: admin lee todo" on public.products;
create policy "products: anon lee los disponibles en categorías visibles"
  on public.products for select to anon
  using (is_available and private.is_category_visible(category_id));
create policy "products: lectura de disponibles, o todo si es admin"
  on public.products for select to authenticated
  using ((select private.is_admin()) or (is_available and private.is_category_visible(category_id)));

-- daily_specials --------------------------------------------------------------------
drop policy "daily_specials: lectura pública de publicados" on public.daily_specials;
drop policy "daily_specials: admin lee todo" on public.daily_specials;
create policy "daily_specials: anon lee los publicados"
  on public.daily_specials for select to anon
  using (is_published);
create policy "daily_specials: lectura de publicados, o todo si es admin"
  on public.daily_specials for select to authenticated
  using ((select private.is_admin()) or is_published);

-- news_posts ------------------------------------------------------------------------
drop policy "news_posts: lectura pública de publicadas" on public.news_posts;
drop policy "news_posts: admin lee todo" on public.news_posts;
create policy "news_posts: anon lee las publicadas"
  on public.news_posts for select to anon
  using (is_published);
create policy "news_posts: lectura de publicadas, o todo si es admin"
  on public.news_posts for select to authenticated
  using ((select private.is_admin()) or is_published);

-- opening_exceptions ----------------------------------------------------------------
drop policy "opening_exceptions: lectura pública de hoy en adelante" on public.opening_exceptions;
drop policy "opening_exceptions: admin lee todo" on public.opening_exceptions;
create policy "opening_exceptions: anon lee de hoy en adelante"
  on public.opening_exceptions for select to anon
  using (date >= (select private.today_ar()));
create policy "opening_exceptions: lectura de hoy en adelante, o todo si es admin"
  on public.opening_exceptions for select to authenticated
  using ((select private.is_admin()) or date >= (select private.today_ar()));

-- gallery_items ---------------------------------------------------------------------
drop policy "gallery_items: lectura pública de publicados" on public.gallery_items;
drop policy "gallery_items: admin lee todo" on public.gallery_items;
create policy "gallery_items: anon lee los publicados"
  on public.gallery_items for select to anon
  using (is_published);
create policy "gallery_items: lectura de publicados, o todo si es admin"
  on public.gallery_items for select to authenticated
  using ((select private.is_admin()) or is_published);

-- tour_images -----------------------------------------------------------------------
drop policy "tour_images: lectura pública de publicadas" on public.tour_images;
drop policy "tour_images: admin lee todo" on public.tour_images;
create policy "tour_images: anon lee las publicadas"
  on public.tour_images for select to anon
  using (is_published);
create policy "tour_images: lectura de publicadas, o todo si es admin"
  on public.tour_images for select to authenticated
  using ((select private.is_admin()) or is_published);

-- trainings -------------------------------------------------------------------------
drop policy "trainings: lectura pública de publicadas" on public.trainings;
drop policy "trainings: admin lee todo" on public.trainings;
create policy "trainings: anon lee las publicadas"
  on public.trainings for select to anon
  using (is_published);
create policy "trainings: lectura de publicadas, o todo si es admin"
  on public.trainings for select to authenticated
  using ((select private.is_admin()) or is_published);

-- training_images -------------------------------------------------------------------
drop policy "training_images: lectura pública si la capacitación está publicada" on public.training_images;
drop policy "training_images: admin lee todo" on public.training_images;
create policy "training_images: anon lee las de capacitaciones publicadas"
  on public.training_images for select to anon
  using (exists (
    select 1 from public.trainings t
    where t.id = training_images.training_id and t.is_published
  ));
create policy "training_images: lectura de publicadas, o todo si es admin"
  on public.training_images for select to authenticated
  using ((select private.is_admin()) or exists (
    select 1 from public.trainings t
    where t.id = training_images.training_id and t.is_published
  ));
