-- Three-part TRT drama documented in contemporary listings.
-- https://egazete.cumhuriyet.com.tr/katalog/192/1989/7/17/4
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kirli-sari', 'Kirli Sarı', 1989, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/34', ARRAY[3], 'TRT 1');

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
  ('kirli-sari', 'publisher-emin-and', 'Emin And', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'publisher-ilknur-bozkurt', 'İlknur Bozkurt', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'publisher-meltem-savci', 'Meltem Savcı', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'publisher-kanat-tibet', 'Kanat Tibet', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'tvmaze-98600', 'Cengiz Sezici', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'publisher-ulku-ulker', 'Ülkü Ülker', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'publisher-ayten-gonen', 'Ayten Gönen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'publisher-hacer-yucel', 'Hacer Yücel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'publisher-atilla-candemir', 'Atilla Candemir', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52'),
  ('kirli-sari', 'publisher-inci-aral', 'İnci Aral', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-02/52')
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
