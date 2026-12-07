-- Original TRT broadcasts. The final İbiş broadcast run superseded the initial six-episode proposal.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ibisin-ruyasi', 'İbiş’in Rüyası', 1979, 'Drama', 'drama', 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/3C/10347814SAM%C4%B0%20OKUMU%C5%9E.pdf#page=194', 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/3C/10347814SAM%C4%B0%20OKUMU%C5%9E.pdf#page=194', ARRAY[10], 'TRT 1'),
  ('gurbet-sancisi-1979', 'Gurbet Sancısı', 1979, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/milliyet2/1979-04-07/8', 'https://www.gastearsivi.com/gazete/milliyet2/1979-04-07/8', ARRAY[4], 'TRT 1');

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
  ('ibisin-ruyasi', 'publisher-munir-ozkul', 'Münir Özkul', 'actor', 'İbiş', 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/3C/10347814SAM%C4%B0%20OKUMU%C5%9E.pdf#page=194'),
  ('ibisin-ruyasi', 'publisher-meral-zeren', 'Meral Zeren', 'actor', NULL, 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/3C/10347814SAM%C4%B0%20OKUMU%C5%9E.pdf#page=194'),
  ('ibisin-ruyasi', 'tvmaze-411494', 'Güner Özkul', 'actor', NULL, 'https://kalemkahveklavye.com/yerli-diziler-tarihinde-kitap-uyarlamalari/'),
  ('ibisin-ruyasi', 'publisher-yildirim-yanilmaz', 'Yıldırım Yanılmaz', 'actor', NULL, 'https://kalemkahveklavye.com/yerli-diziler-tarihinde-kitap-uyarlamalari/'),
  ('ibisin-ruyasi', 'publisher-diler-sarac', 'Diler Saraç', 'actor', NULL, 'https://kalemkahveklavye.com/yerli-diziler-tarihinde-kitap-uyarlamalari/'),
  ('ibisin-ruyasi', 'publisher-sirri-gultekin', 'Sırrı Gültekin', 'director', NULL, 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/3C/10347814SAM%C4%B0%20OKUMU%C5%9E.pdf#page=194'),
  ('ibisin-ruyasi', 'publisher-tarik-bugra', 'Tarık Buğra', 'writer', NULL, 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/3C/10347814SAM%C4%B0%20OKUMU%C5%9E.pdf#page=197'),
  ('gurbet-sancisi-1979', 'publisher-ulku-ulker', 'Ülkü Ülker', 'actor', NULL, 'https://www.sinematurk.com/film/7802-gurbet-sancisi'),
  ('gurbet-sancisi-1979', 'publisher-orcun-sonat', 'Orçun Sonat', 'actor', NULL, 'https://www.sinematurk.com/film/7802-gurbet-sancisi'),
  ('gurbet-sancisi-1979', 'publisher-kadir-savun', 'Kadir Savun', 'actor', NULL, 'https://www.sinematurk.com/film/7802-gurbet-sancisi'),
  ('gurbet-sancisi-1979', 'publisher-recep-filiz', 'Recep Filiz', 'actor', NULL, 'https://www.sinematurk.com/film/7802-gurbet-sancisi'),
  ('gurbet-sancisi-1979', 'publisher-muruvvet-issever', 'Mürüvvet İşsever', 'actor', NULL, 'https://www.sinematurk.com/film/7802-gurbet-sancisi'),
  ('gurbet-sancisi-1979', 'publisher-ulku-ergoksel', 'Ülkü Ergöksel', 'actor', NULL, 'https://www.sinematurk.com/film/7802-gurbet-sancisi'),
  ('gurbet-sancisi-1979', 'publisher-tanju-turunc', 'Tanju Turunç', 'director', NULL, 'https://www.sinematurk.com/film/7802-gurbet-sancisi'),
  ('gurbet-sancisi-1979', 'publisher-erkan-dogan', 'Erkan Doğan', 'writer', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1979-04-07/8')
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
