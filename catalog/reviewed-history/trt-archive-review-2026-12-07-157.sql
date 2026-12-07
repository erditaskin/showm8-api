-- Cast roles printed in Milliyet's October 7, 1976 broadcast schedule.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

WITH reviewed(id, name, role) AS (
  VALUES
    ('publisher-melek-tartan', 'Melek Tartan', 'Jenny'),
    ('publisher-nihal-turkmen', 'Nihal Türkmen', 'Trina'),
    ('publisher-saim-alpago', 'Saim Alpago', 'Bay Hyde')
), additions AS (
  SELECT jsonb_agg(jsonb_build_object(
    'id', id, 'name', reviewed.name, 'kind', 'actor', 'character', role,
    'source', 'https://www.gastearsivi.com/gazete/milliyet2/1976-10-07/8'
  ) ORDER BY id) AS credits
  FROM reviewed
  WHERE NOT EXISTS (
    SELECT 1 FROM app_reference AS reference
    CROSS JOIN LATERAL jsonb_array_elements(reference.value->'annemi-hatirliyorum') AS existing
    WHERE reference.name = 'credits' AND existing->>'kind' = 'actor'
      AND (existing->>'id' = reviewed.id OR existing->>'name' = reviewed.name)
  )
)
UPDATE app_reference AS reference
SET value = jsonb_set(value, '{annemi-hatirliyorum}', (value->'annemi-hatirliyorum') || additions.credits)
FROM additions
WHERE reference.name = 'credits' AND jsonb_typeof(value->'annemi-hatirliyorum') = 'array'
  AND additions.credits IS NOT NULL;

COMMIT;
