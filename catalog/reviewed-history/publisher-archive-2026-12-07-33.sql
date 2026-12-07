-- Seven original episodes preserved by Kanal D.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('oyun-bitti', 'Oyun Bitti', 2007, 'Komedi', 'comedy', 'https://socinety.com/tr/show/oyun-bitti-2007', 'https://www.kanald.com.tr/oyun-bitti', ARRAY[7], 'Kanal D');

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
  ('oyun-bitti', 'publisher-azra-akin', 'Azra Akın', 'actor', 'Dilan', 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'tvmaze-218140', 'Mert Öcal', 'actor', 'Murat', 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'tvmaze-385422', 'Yeliz Şar', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-baran-ayhan', 'Baran Ayhan', 'actor', 'Şahin', 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'tvmaze-137626', 'Zeki Alasya', 'actor', 'Tahsin', 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-ayla-algan', 'Ayla Algan', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'tvmaze-138444', 'Tarık Papuççuoğlu', 'actor', 'Şehmuz', 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-fusun-gunugur', 'Füsun Günuğur', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-sahap-sayilgan', 'Şahap Sayılgan', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-gulseren-gurtunca', 'Gülseren Gürtunca', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-veysel-diker', 'Veysel Diker', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-onuryay-evrentan', 'Onuryay Evrentan', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-erdem-bas', 'Erdem Baş', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'tvmaze-143148', 'Mine Kılıç', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-alona-atamer', 'Alona Atamer', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-mazlum-kiper', 'Mazlum Kiper', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-yesim-gul-aksar', 'Yeşim Gül Akşar', 'actor', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'pilot-onur-tan', 'Onur Tan', 'director', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007'),
  ('oyun-bitti', 'publisher-resul-ertas', 'Resul Ertaş', 'writer', NULL, 'https://socinety.com/tr/show/oyun-bitti-2007')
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
