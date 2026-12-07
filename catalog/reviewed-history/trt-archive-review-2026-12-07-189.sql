\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

UPDATE app_reference
SET value = jsonb_set(value, '{dostlarimiz}', (value->'dostlarimiz') || jsonb_build_array(
  jsonb_build_object('id', 'tvmaze-136514', 'name', 'Ali İpin', 'kind', 'actor', 'character', 'Salih',
    'source', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-06-03/40')
))
WHERE name = 'credits' AND jsonb_typeof(value->'dostlarimiz') = 'array'
  AND NOT (value->'dostlarimiz' @> '[{"id":"tvmaze-136514","kind":"actor"}]');

COMMIT;
