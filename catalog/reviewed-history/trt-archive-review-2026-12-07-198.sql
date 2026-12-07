-- Early Ferhan Şensoy productions. The 1978 Bizim Sınıf is distinct from the 1988 TRT series.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bizim-sinif-1978', 'Bizim Sınıf', 1978, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tele_magazin/1984-09-03/5', 'https://www.ortaoyuncular.com/ferhan-sensoy', ARRAY[2], 'TRT 1'),
  ('giyim-kusam-dunyasi', 'Giyim Kuşam Dünyası', 1978, 'Komedi', 'comedy', 'https://www.ortaoyuncular.com/ferhan-sensoy', 'https://www.gastearsivi.com/gazete/milliyet2/1978-06-25/10', ARRAY[6], 'TRT 1');

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed platform identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', platform,
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       number || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('bizim-sinif-1978', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'actor', 'Adnan', 'https://www.gastearsivi.com/gazete/tele_magazin/1984-09-03/5'),
  ('bizim-sinif-1978', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'writer', NULL, 'https://www.ortaoyuncular.com/ferhan-sensoy'),
  ('bizim-sinif-1978', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'director', NULL, 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/5D/5d4b46b17113c.pdf#page=62'),
  ('giyim-kusam-dunyasi', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'actor', NULL, 'https://www.ortaoyuncular.com/ferhan-sensoy'),
  ('giyim-kusam-dunyasi', 'publisher-aytac-oztuna', 'Aytaç Öztuna', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1978-08-14/28'),
  ('giyim-kusam-dunyasi', 'publisher-filiz-sertoz', 'Filiz Sertöz', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1978-08-14/28'),
  ('giyim-kusam-dunyasi', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'director', NULL, 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/5D/5d4b46b17113c.pdf#page=62'),
  ('giyim-kusam-dunyasi', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'writer', NULL, 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/5D/5d4b46b17113c.pdf#page=62')
), by_series AS (
  SELECT slug, jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'id', reviewed.id, 'name', name, 'kind', kind, 'character', character,
    'source', credit_source
  ))) AS credits
  FROM reviewed
  GROUP BY slug
)
INSERT INTO app_reference (name, value)
SELECT 'credits', jsonb_object_agg(slug, credits) FROM by_series
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value;

COMMIT;
