-- First documented TRT listing and contemporary 65th-episode finale notice.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('erikcigiller', 'Erikçigiller', 1985, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-04-27/9', ARRAY[65], 'TRT 1');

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
  ('erikcigiller', 'publisher-ihsan-sanivar', 'İhsan Sanıvar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-jale-aylanc', 'Jale Aylanç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-nurhan-karadag', 'Nurhan Karadağ', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-serpil-akcan', 'Serpil Akcan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-vural-demirel', 'Vural Demirel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-sukru-ustun', 'Şükrü Üstün', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-yusuf-saglam', 'Yusuf Sağlam', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-nigar-bozkir', 'Nigâr Bozkır', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-beliz-islek', 'Beliz İşlek', 'actor', 'Kezban', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-04-27/9'),
  ('erikcigiller', 'publisher-selma-kalender', 'Selma Kalender', 'actor', 'Şerife', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-04-27/9'),
  ('erikcigiller', 'publisher-mete-yildizci', 'Mete Yıldızcı', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34'),
  ('erikcigiller', 'publisher-yavuz-tarakcioglu', 'Yavuz Tarakçıoğlu', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1985-10-21/34')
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
