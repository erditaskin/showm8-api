-- İbrahim Başar's production notes distinguish the production year from the TRT premiere.
-- https://www.gastearsivi.com/gazete/milliyet2/1989-06-10/15
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

UPDATE shows
SET year = 1989,
    metadata = metadata || '{"productionYear":"1987","firstAirDate":"1989-06-10"}'::jsonb
WHERE slug = 'belene' AND (year = 1987 OR metadata->'productionYear' = '1987'::jsonb)
  AND metadata->>'sourceUrl' = 'https://ibrahimbasar.wordpress.com/belene/';

UPDATE episodes AS episode
SET title = reviewed.title
FROM (VALUES
  (1, 'Gece Kuşatması'),
  (2, 'Karanlığa Yolculuk'),
  (3, 'Kimliksiz İnsanlar'),
  (4, 'Ve Tuna')
) AS reviewed(number, title)
WHERE episode.show_slug = 'belene' AND episode.season = 1 AND episode.number = reviewed.number
  AND episode.title = reviewed.number || '. Bölüm';

WITH reviewed(id, name) AS (
  VALUES
    ('tvmaze-139008', 'Mehmet Aslantuğ'),
    ('publisher-selda-ozer', 'Selda Özer'),
    ('publisher-orcun-sonat', 'Orçun Sonat'),
    ('publisher-ismet-ustekin', 'İsmet Üstekin'),
    ('tvmaze-181212', 'Salih Kalyon')
), additions AS (
  SELECT jsonb_agg(jsonb_build_object('id', id, 'name', reviewed.name, 'kind', 'actor',
    'source', 'https://www.tabii.com/tr/detail/6877/belene')) AS credits
  FROM reviewed
  WHERE NOT EXISTS (
    SELECT 1 FROM app_reference AS reference
    WHERE reference.name = 'credits'
      AND reference.value->'belene' @> jsonb_build_array(jsonb_build_object('id', reviewed.id, 'kind', 'actor'))
  )
)
UPDATE app_reference
SET value = jsonb_set(value, '{belene}', (value->'belene') || additions.credits)
FROM additions
WHERE name = 'credits' AND jsonb_typeof(value->'belene') = 'array'
  AND additions.credits IS NOT NULL;

COMMIT;
