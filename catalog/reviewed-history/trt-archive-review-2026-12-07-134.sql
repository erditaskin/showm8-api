-- TRT series verified against broadcast and production records.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('manken', 'Manken', 1989, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/53', ARRAY[3], 'TRT 1'),
  ('tembel-ahmet', 'Tembel Ahmet', 1990, 'Drama', 'drama', 'https://www.sinemalar.com/dizi/68254/tembel-ahmet', 'https://www.aksam.com.tr/yasam/mehmet-cevik-ciftlik-bank-son-dakika-mehmet-cevik-kimdir/haber-721040', ARRAY[4], 'TRT 1');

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
  ('manken', 'publisher-omer-colakoglu', 'Ömer Çolakoğlu', 'actor', 'Aykut', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14'),
  ('manken', 'tvmaze-98146', 'Atilla Saral', 'actor', 'Mehmet Emin', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14'),
  ('manken', 'publisher-petek-sarman', 'Petek Şarman', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14'),
  ('manken', 'publisher-turgay-betil', 'Turgay Betil', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14'),
  ('manken', 'publisher-guzin-ozyagcilar', 'Güzin Özyağcılar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14'),
  ('manken', 'tvmaze-181212', 'Salih Kalyon', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14'),
  ('manken', 'publisher-altug-savasal', 'Altuğ Savaşal', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14'),
  ('manken', 'publisher-okan-uysaler', 'Okan Uysaler', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/14'),
  ('tembel-ahmet', 'tvmaze-180991', 'Mehmet Çevik', 'actor', NULL, 'https://www.sinemalar.com/dizi/68254/tembel-ahmet'),
  ('tembel-ahmet', 'publisher-baran-ismail-das', 'Baran İsmail Daş', 'actor', NULL, 'https://www.sinemalar.com/dizi/68254/tembel-ahmet'),
  ('tembel-ahmet', 'publisher-ayhan-ahiskal', 'Ayhan Ahıskal', 'actor', NULL, 'https://www.sinemalar.com/dizi/68254/tembel-ahmet'),
  ('tembel-ahmet', 'publisher-aksel-ahiskal', 'Aksel Ahıskal', 'actor', NULL, 'https://www.sinemalar.com/dizi/68254/tembel-ahmet'),
  ('tembel-ahmet', 'publisher-hakan-kuvvetli', 'Hakan Kuvvetli', 'actor', NULL, 'https://www.sinemalar.com/dizi/68254/tembel-ahmet'),
  ('tembel-ahmet', 'publisher-tufan-guner', 'Tufan Güner', 'director', NULL, 'https://www.sinemalar.com/dizi/68254/tembel-ahmet'),
  ('tembel-ahmet', 'publisher-tufan-guner', 'Tufan Güner', 'writer', NULL, 'https://www.sinemalar.com/dizi/68254/tembel-ahmet')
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
