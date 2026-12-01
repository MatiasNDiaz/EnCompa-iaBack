-- =============================================================================
-- Prompt 19 · Una sola franja por día en el horario semanal.
--
-- El panel ya no tiene "Agregar otro horario": cada día abre y cierra una vez (con
-- "Cierra al día siguiente" si pasa la medianoche). La forma del dato NO cambia (sigue
-- siendo un arreglo de franjas por día, ahora de 0 o 1).
--
-- No se toca private.is_valid_opening_hours (sigue validando orden, cruce de medianoche,
-- etc.): se suma una regla aparte. Antes de aplicarla se verificó que ningún día tuviera
-- dos franjas (local y producción, 01/12/2026), así que no hay datos que migrar.
-- =============================================================================

create function private.has_one_range_per_day(hours jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(
    bool_and(jsonb_typeof(item -> 'ranges') = 'array' and jsonb_array_length(item -> 'ranges') <= 1),
    true
  )
  from jsonb_array_elements(hours) as item;
$$;

comment on function private.has_one_range_per_day(jsonb) is
  'Horario semanal: como máximo una franja por día (Prompt 19).';

-- Igual que is_valid_opening_hours: el CHECK se evalúa con el rol de quien guarda (el admin).
revoke all on function private.has_one_range_per_day(jsonb) from public, anon, authenticated;
grant execute on function private.has_one_range_per_day(jsonb) to authenticated, service_role;

alter table public.site_settings
  add constraint site_settings_one_range_per_day
  check (opening_hours is null or private.has_one_range_per_day(opening_hours));
