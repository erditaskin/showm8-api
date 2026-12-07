-- The initial Star 1 order was extended to 50 episodes. HBB continued with 16.
-- Full schedule: https://www.turkcewiki.tr-tr.nina.az/Portatif_H%C3%BCseyin.html
-- Total corroboration: https://sinematurkiye.com/dizi/portatif-huseyin
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

INSERT INTO seasons (show_slug, number)
SELECT slug, 2 FROM shows WHERE slug = 'portatif-huseyin' AND year = 1991
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT show_slug, season.number, episode.number,
       (episode.number + CASE WHEN season.number = 2 THEN 50 ELSE 0 END) || '. Bölüm'
FROM seasons AS season
CROSS JOIN LATERAL generate_series(
  CASE WHEN season.number = 1 THEN 27 ELSE 1 END,
  CASE WHEN season.number = 1 THEN 50 ELSE 16 END
) AS episode(number)
WHERE show_slug = 'portatif-huseyin' AND season.number IN (1, 2)
ON CONFLICT DO NOTHING;

UPDATE app_reference
SET value = jsonb_set(value, '{portatif-huseyin}', (value->'portatif-huseyin') || jsonb_build_array(
  jsonb_build_object(
    'id', 'publisher-umit-volkan', 'name', 'Ümit Volkan', 'kind', 'director',
    'source', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-10/15'
  )
))
WHERE name = 'credits' AND jsonb_typeof(value->'portatif-huseyin') = 'array'
  AND NOT (value->'portatif-huseyin' @> '[{"id":"publisher-umit-volkan","kind":"director"}]');

COMMIT;
