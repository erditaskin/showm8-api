-- Cast from Kuş Yemi, confirmed as a new installment in the February 12, 1981 schedule.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

WITH reviewed(id, name, role) AS (
  VALUES
    ('publisher-nurhan-nur', 'Nurhan Nur', 'Büyükanne'),
    ('publisher-suat-ozbek', 'Suat Özbek', 'Torun'),
    ('publisher-savas-dincel', 'Savaş Dinçel', NULL),
    ('publisher-aydemir-fosforoglu', 'Aydemir Fosforoğlu', NULL)
), additions AS (
  SELECT jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'id', id, 'name', reviewed.name, 'kind', 'actor', 'character', role,
    'source', CASE WHEN role IS NOT NULL THEN 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1984/8/19/4'
                   ELSE 'https://www.gastearsivi.com/gazete/milliyet2/1981-02-12/8' END
  )) ORDER BY id) AS credits
  FROM reviewed
  WHERE NOT EXISTS (
    SELECT 1 FROM app_reference AS reference
    CROSS JOIN LATERAL jsonb_array_elements(reference.value->'hikayelerden-biri') AS existing
    WHERE reference.name = 'credits' AND existing->>'kind' = 'actor'
      AND (existing->>'id' = reviewed.id OR existing->>'name' = reviewed.name)
  )
)
UPDATE app_reference AS reference
SET value = jsonb_set(value, '{hikayelerden-biri}', (value->'hikayelerden-biri') || additions.credits)
FROM additions
WHERE reference.name = 'credits' AND jsonb_typeof(value->'hikayelerden-biri') = 'array'
  AND additions.credits IS NOT NULL;

COMMIT;
