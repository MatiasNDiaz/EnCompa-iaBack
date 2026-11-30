-- =============================================================================
-- Actualización en vivo de la web pública (Prompt 17, auditoría H2).
--
-- Cuando el admin guarda algo, la Server Action invalida la caché de Next.js y después
-- llama a public.notify_site_update(scope). Esa función manda un Broadcast al canal
-- PRIVADO `site-updates` con un payload mínimo { scope, at } (sin datos). Las páginas
-- abiertas lo reciben y se refrescan solas.
--
-- Por qué así:
-- - Broadcast y no Postgres Changes: más liviano y llega DESPUÉS de invalidar la caché
--   (con Postgres Changes el visitante podría recargar datos viejos).
-- - Desde la base y no con la API REST: la API REST necesita la clave secreta, que este
--   proyecto no usa en el front. Acá alcanza con la sesión del admin.
-- - Canal privado (Realtime Authorization): cualquiera puede RECIBIR en `site-updates`,
--   nadie puede ENVIAR desde el cliente (no hay política de INSERT), así nadie con la
--   clave pública puede hacer recargar la web de todos.
-- =============================================================================

-- Recibir: anon y authenticated, solo broadcasts del canal site-updates.
create policy "site-updates: cualquiera recibe los avisos de cambios"
  on realtime.messages for select to anon, authenticated
  using (realtime.topic() = 'site-updates' and extension = 'broadcast');

-- Enviar: solo el admin, y solo a través de esta función.
create function public.notify_site_update(scope text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not (select private.is_admin()) then
    raise exception 'Solo el administrador puede avisar cambios.' using errcode = '42501';
  end if;
  if scope is null or scope not in ('menu', 'specials', 'hours', 'news') then
    raise exception 'Aviso de cambios inválido: %', scope using errcode = '22023';
  end if;
  perform realtime.send(
    jsonb_build_object('scope', scope, 'at', now()),
    'site-update',
    'site-updates',
    true
  );
end;
$$;

comment on function public.notify_site_update(text) is
  'Avisa a las páginas públicas abiertas que cambió algo (scope: menu, specials, hours, news). Solo admin. Se llama después de invalidar la caché.';

revoke all on function public.notify_site_update(text) from public, anon;
grant execute on function public.notify_site_update(text) to authenticated;
