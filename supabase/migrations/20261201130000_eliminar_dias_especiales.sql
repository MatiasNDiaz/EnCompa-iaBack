-- =============================================================================
-- Prompt 19 · Se borran los días especiales (OK de Mati, 01/12/2026).
--
-- Desde el Prompt 19 ni el panel ni la web los usan: un día distinto (feriado, evento)
-- se avisa con Novedades. Datos al 01/12/2026: 0 filas en local y 0 en producción.
--
-- ORDEN EN PRODUCCIÓN: aplicar DESPUÉS de que esté publicada la web del Prompt 19
-- (la anterior todavía lee esta tabla).
--
-- Se conservan private.today_ar() (la usa "sin stock por hoy") y las funciones de
-- validación de franjas (las usa el horario semanal).
-- =============================================================================

drop function if exists public.purge_past_opening_exceptions();
-- Borra también sus políticas, su trigger y sus índices.
drop table if exists public.opening_exceptions;
