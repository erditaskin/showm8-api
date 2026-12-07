BEGIN;
SELECT pg_advisory_xact_lock(57388221);

-- The April 1982 schedule identifies the television director.
UPDATE app_reference
SET value = jsonb_set(value, '{deli-1982}', (value->'deli-1982') || jsonb_build_array(
  jsonb_build_object(
    'id', 'publisher-husamettin-unluoglu',
    'name', 'Hüsamettin Ünlüoğlu',
    'kind', 'director',
    'source', 'https://egazetetest.cumhuriyet.com.tr/en/catalog/192/1982/4/12/4'
  )
))
WHERE name = 'credits'
  AND jsonb_typeof(value->'deli-1982') = 'array'
  AND NOT (value->'deli-1982' @> '[{"kind":"director"}]');

COMMIT;
