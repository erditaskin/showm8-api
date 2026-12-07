-- Original runs of two short-lived 2007 series.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('mahser-nabuccunun-zehri', 'Mahşer: Nabucco’nun Zehri', 2007, 'Drama', 'drama', 'https://forum.donanimhaber.com/mahser--19529077', 'https://www.youtube.com/watch?v=yB-8MLRIeek', ARRAY[4], 'atv'),
  ('eksik-etek', 'Eksik Etek', 2007, 'Drama', 'drama', 'https://www.sinemalar.com/film/9921/eksik-etek', 'https://sinemaz.com/dizi/eksik-etek', ARRAY[3], 'Show TV');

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
  ('mahser-nabuccunun-zehri', 'tvmaze-190883', 'İpek Tuzcuoğlu', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'tvmaze-134334', 'Mahir Günşiray', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'publisher-ahmet-uz', 'Ahmet Uz', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'publisher-ali-basar', 'Ali Başar', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'tvmaze-310370', 'İstemi Betil', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'publisher-jess-molho', 'Jess Molho', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'publisher-sahnaz-cakiralp', 'Şahnaz Çakıralp', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'tvmaze-142574', 'Emre Karayel', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'tvmaze-98160', 'Levent Ülgen', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'tvmaze-214691', 'Kevork Türker', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'tvmaze-157648', 'Burak Tamdoğan', 'actor', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'publisher-koray-demir', 'Koray Demir', 'director', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'publisher-memed-onur-ozkok', 'Memed Onur Özkök', 'writer', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('mahser-nabuccunun-zehri', 'publisher-aydin-sanli', 'Aydın Şanlı', 'writer', NULL, 'https://forum.donanimhaber.com/mahser--19529077'),
  ('eksik-etek', 'tvmaze-190714', 'Perihan Savaş', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'tvmaze-138792', 'Özlem Conker', 'actor', 'Deniz', 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'tvmaze-190320', 'Civan Canova', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'tvmaze-435279', 'Selma Kutluğ', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'tvmaze-123031', 'Mete Horozoğlu', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'tvmaze-138680', 'Umut Karadağ', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-kayra-senocak', 'Kayra Şenocak', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'tvmaze-377713', 'Emel Göksu', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-zeynep-copur', 'Zeynep Çopur', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-serhat-yigit', 'Serhat Yiğit', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-kemal-pekser', 'Kemal Pekser', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-levent-uzunbilek', 'Levent Uzunbilek', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-deniz-yesil', 'Deniz Yeşil', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-petek-erture', 'Petek Ertüre', 'actor', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'wikidata-q6076918', 'Murat Saraçoğlu', 'director', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-canan-celik', 'Canan Çelik', 'director', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek'),
  ('eksik-etek', 'publisher-seval-bozkurt', 'Seval Bozkurt', 'writer', NULL, 'https://www.sinemalar.com/film/9921/eksik-etek')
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
