-- Preserve archived broadcasts that cannot yet be linked to a numbered episode.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

WITH reviewed(slug, evidence) AS (
  VALUES
    ('hanife-hala', '[
      {"date":"1974-10-15","title":"Eski Paralar","source":"https://www.gastearsivi.com/gazete/milliyet2/1974-10-15/8"},
      {"date":"1975-02-20","title":"A.B.C.","source":"https://www.gastearsivi.com/gazete/hey/1975-02-19/63"}
    ]'::jsonb),
    ('sakinler-apartmani', '[
      {"date":"1977-07-23","title":"Curcuna","source":"https://www.gastearsivi.com/gazete/milliyet2/1977-07-23/8"},
      {"date":"1977-07-30","title":"Elele","source":"https://www.gastearsivi.com/gazete/milliyet2/1977-07-30/8"}
    ]'::jsonb),
    ('mahmut-mangal', '[
      {"date":"1980-05-24","source":"https://www.gastearsivi.com/gazete/tele_magazin/1980-05-19/3"},
      {"date":"1980-06-07","source":"https://www.gastearsivi.com/gazete/tele_magazin/1980-06-02/3"}
    ]'::jsonb)
)
UPDATE shows s
SET metadata = jsonb_set(s.metadata, '{unnumberedBroadcasts}', to_jsonb(reviewed.evidence::text))
FROM reviewed
WHERE s.slug = reviewed.slug AND (s.metadata->'unnumberedBroadcasts' IS NULL OR s.metadata->'unnumberedBroadcasts' = reviewed.evidence);

WITH additions(slug, id, name, kind, source) AS (
  VALUES
    ('hanife-hala', 'publisher-ekmel-hurol', 'Ekmel Hürol', 'actor', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
    ('mahmut-mangal', 'publisher-muzaffer-izgu', 'Muzaffer İzgü', 'writer', 'https://teis.yesevi.edu.tr/madde-detay/izgu-muzaffer/hale-sert')
), patch AS (
  SELECT jsonb_object_agg(a.slug, (r.value->a.slug) || jsonb_build_array(to_jsonb(a) - 'slug')) AS entries
  FROM additions a JOIN app_reference r ON r.name = 'credits' AND r.value ? a.slug
  WHERE NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(r.value->a.slug) e
    WHERE catalog_canonical_person(e->>'id') = catalog_canonical_person(a.id)
      AND e->>'kind' = a.kind
  )
)
UPDATE app_reference r SET value = r.value || patch.entries
FROM patch WHERE r.name = 'credits' AND patch.entries IS NOT NULL;

COMMIT;
