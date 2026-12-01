-- =============================================================================
-- PROPUESTA — NO APLICADA (Prompt 19, Etapa 4). Requiere el OK de Mati.
--
-- Borra los días especiales de la base: desde el Prompt 19 ni el panel ni la web los usan
-- (los días distintos se avisan con Novedades). Está fuera de supabase/migrations para que
-- `db push` no la aplique por error.
--
-- Datos al 01/12/2026: 0 filas en local y 0 en producción.
--
-- Para aplicarla, con OK:
--   1. Copiarla a supabase/migrations/<fecha>_eliminar_dias_especiales.sql
--   2. Sacar de los tests pgTAP lo que nombre opening_exceptions (hoy: ninguno) y regenerar
--      los tipos del front (npm run types:gen).
--   3. npm run db:test (local) y después `npx supabase db push` (producción, lo corre Mati).
--
-- Se conservan private.today_ar() (la usa "sin stock por hoy") y las funciones de
-- validación de franjas (las usa el horario semanal).
-- =============================================================================

drop function if exists public.purge_past_opening_exceptions();
-- Borra también sus políticas, su trigger y sus índices.
drop table if exists public.opening_exceptions;
