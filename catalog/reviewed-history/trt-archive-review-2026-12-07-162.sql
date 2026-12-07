-- March–April 1981 TRT broadcast, produced in 1980.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('alcaktan-ucan-guvercin', 'Alçaktan Uçan Güvercin', 1981, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/3/26/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/9/4', ARRAY[3], 'TRT 1');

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
  ('alcaktan-ucan-guvercin', 'publisher-serpil-cakmakli', 'Serpil Çakmaklı', 'actor', 'Menekşe Çalık', 'https://www.gastearsivi.com/gazete/tvde7gun/1981-03-30/27'),
  ('alcaktan-ucan-guvercin', 'publisher-emel-tumer', 'Emel Tümer', 'actor', 'Melike', 'https://www.gastearsivi.com/gazete/milliyet2/1981-04-02/10'),
  ('alcaktan-ucan-guvercin', 'tvmaze-166067', 'Menderes Samancılar', 'actor', NULL, 'https://www.onkajans.com/alcaktan-ucan-guvercin'),
  ('alcaktan-ucan-guvercin', 'tvmaze-310371', 'Baykal Saran', 'actor', NULL, 'https://www.onkajans.com/alcaktan-ucan-guvercin'),
  ('alcaktan-ucan-guvercin', 'publisher-ihsan-yuce', 'İhsan Yüce', 'actor', NULL, 'https://www.onkajans.com/alcaktan-ucan-guvercin'),
  ('alcaktan-ucan-guvercin', 'publisher-ferdi-atuner', 'Ferdi Atuner', 'actor', NULL, 'https://www.onkajans.com/alcaktan-ucan-guvercin'),
  ('alcaktan-ucan-guvercin', 'publisher-ali-yalaz', 'Ali Yalaz', 'actor', NULL, 'https://www.onkajans.com/alcaktan-ucan-guvercin'),
  ('alcaktan-ucan-guvercin', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/3/26/4'),
  ('alcaktan-ucan-guvercin', 'publisher-unal-kupeli', 'Ünal Küpeli', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/3/26/4')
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
