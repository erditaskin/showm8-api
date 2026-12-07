-- TRT broadcast cut: two 55-minute installments listed in the contemporary press.
-- Second broadcast listing: https://egazete.cumhuriyet.com.tr/en/catalog/192/1990/9/27/4
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kara-elmas', 'Kara Elmas', 1990, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-09-16/66', ARRAY[2], 'TRT 1');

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
  ('kara-elmas', 'publisher-tanju-korel', 'Tanju Korel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4'),
  ('kara-elmas', 'tvmaze-136610', 'Hülya Darcan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4'),
  ('kara-elmas', 'publisher-salih-kirmizi', 'Salih Kırmızı', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4'),
  ('kara-elmas', 'publisher-reha-yeprem', 'Reha Yeprem', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4'),
  ('kara-elmas', 'publisher-atilla-ergun', 'Atilla Ergün', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4'),
  ('kara-elmas', 'publisher-sirri-elitas', 'Sırrı Elitaş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4'),
  ('kara-elmas', 'publisher-adem-ayral', 'Adem Ayral', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4'),
  ('kara-elmas', 'publisher-murat-aykac-erginoz', 'Murat Aykaç Erginöz', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4'),
  ('kara-elmas', 'publisher-tanju-korel', 'Tanju Korel', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/9/20/4')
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
