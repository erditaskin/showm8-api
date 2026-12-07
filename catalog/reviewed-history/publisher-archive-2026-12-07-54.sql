-- The 2006 TMC production is distinct from the 1992 series of the same name.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('taslarin-sirri-2006', 'Taşların Sırrı', 2006, 'Fantastik', 'fantasy', 'https://www.sinematurk.com/film/17559-taslarin-sirri', 'https://abis-files.yasar.edu.tr/avesis/4f10911d-2f8d-4f41-bfa0-2e1b1c058aaa#page=136', ARRAY[6], 'Star TV');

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
  ('taslarin-sirri-2006', 'tvmaze-137997', 'Güven Kıraç', 'actor', 'Abdi', 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'tvmaze-136753', 'Ayşenil Şamlıoğlu', 'actor', 'Işık Hanım', 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'publisher-bora-topcubasi', 'Bora Topçubaşı', 'actor', 'Kaan', 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'publisher-gokhan-cetin', 'Gökhan Çetin', 'actor', NULL, 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'publisher-busra-temelatma', 'Büşra Temelatma', 'actor', NULL, 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'tvmaze-166069', 'Feyza Işık', 'actor', 'Betül', 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'tvmaze-182193', 'Ogün Kaptanoğlu', 'actor', 'Murat', 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'tvmaze-137384', 'Ayça Bingöl', 'actor', 'Gülergül', 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'publisher-pelin-kormukcu', 'Pelin Körmükçü', 'actor', NULL, 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'tvmaze-138684', 'Ebru Aykaç', 'actor', 'Sevinç', 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'publisher-gokhan-atalay', 'Gökhan Atalay', 'actor', 'Tamer', 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'tvmaze-172966', 'Murat Serezli', 'actor', NULL, 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'wikidata-q106416325', 'Şafak Bal', 'director', NULL, 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'pilot-gokhan-horzum', 'Gökhan Horzum', 'writer', NULL, 'https://www.sinematurk.com/film/17559-taslarin-sirri'),
  ('taslarin-sirri-2006', 'wikidata-q6018595', 'Yılmaz Şahin', 'writer', NULL, 'https://www.sinematurk.com/film/17559-taslarin-sirri')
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
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value
WHERE NOT (app_reference.value ?& ARRAY(SELECT slug FROM by_series));

COMMIT;
