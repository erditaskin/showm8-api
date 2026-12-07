-- Period schedules identify the on-screen roles and actual January premiere.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

WITH reviewed(id, role) AS (
  VALUES ('tvmaze-166270', 'Ergin'), ('publisher-sevda-demirel', 'Sevcan')
), revised AS (
  SELECT jsonb_agg(
    CASE WHEN reviewed.id IS NOT NULL
         THEN credit || jsonb_build_object('character', reviewed.role,
           'source', 'https://www.gastearsivi.com/gazete/tvde7gun/1982-01-11/28')
         ELSE credit END ORDER BY ordinal
  ) AS credits
  FROM app_reference AS reference
  CROSS JOIN LATERAL jsonb_array_elements(reference.value->'parkta-bir-sonbahar-gunuydu')
    WITH ORDINALITY AS existing(credit, ordinal)
  LEFT JOIN reviewed ON credit->>'id' = reviewed.id AND credit->>'kind' = 'actor'
    AND NOT (credit ? 'character')
  WHERE reference.name = 'credits'
)
UPDATE app_reference AS reference
SET value = jsonb_set(value, '{parkta-bir-sonbahar-gunuydu}', revised.credits)
FROM revised
WHERE reference.name = 'credits' AND revised.credits IS NOT NULL
  AND value->'parkta-bir-sonbahar-gunuydu' IS DISTINCT FROM revised.credits;

COMMIT;
