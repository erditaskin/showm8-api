-- TRT archive imports. Sevda Kuşun Kanadında season two covers original episodes 9–31.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hangimiz-sevmedik', 'Hangimiz Sevmedik', 2016, 'Komedi', 'comedy', 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/', 'https://www.tabii.com/detail/1889/hangimiz-sevmedik', ARRAY[40], 'TRT 1'),
  ('sevda-kusun-kanadinda', 'Sevda Kuşun Kanadında', 2016, 'Drama', 'drama', 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3', 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum', ARRAY[8,23], 'TRT 1');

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
       (number + COALESCE((SELECT SUM(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('hangimiz-sevmedik', 'tvmaze-111975', 'Can Yaman', 'actor', 'Tarık', 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'tvmaze-139006', 'Selen Soyder', 'actor', 'Itır', 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'tvmaze-138526', 'Yeliz Kuvancı', 'actor', 'Itır', 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'tvmaze-137235', 'Altan Erkekli', 'actor', 'Münir', 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'tvmaze-190300', 'Gül Onat', 'actor', 'Adile', 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'tvmaze-200179', 'Bülent Şakrak', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'tvmaze-193585', 'Mehtap Bayri', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'wikidata-q6047643', 'Metin Balekoğlu', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'publisher-alphan-dikmen', 'Alphan Dikmen', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('hangimiz-sevmedik', 'publisher-basak-angigun', 'Başak Angigün', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/hangimiz-sevmedik/'),
  ('sevda-kusun-kanadinda', 'tvmaze-182192', 'Murat Ünalmış', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'tvmaze-137399', 'Sevtap Özaltun', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'tvmaze-137288', 'Yavuz Bingöl', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'tvmaze-137273', 'Ufuk Bayraktar', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'tvmaze-134641', 'Müge Boz', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'tvmaze-161313', 'Özge Sezince', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'publisher-timur-olkebas', 'Timur Ölkebaş', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'tvmaze-245407', 'Ceyda Olguner', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'tvmaze-189184', 'Bahadır Yenişehirlioğlu', 'actor', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'publisher-ayhan-ozen', 'Ayhan Özen', 'director', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'publisher-yasin-uslu', 'Yasin Uslu', 'director', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'publisher-mesut-ucakan', 'Mesut Uçakan', 'director', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'publisher-oktay-berber', 'Oktay Berber', 'writer', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'publisher-mustafa-burak-dogu', 'Mustafa Burak Doğu', 'writer', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'publisher-selma-haciosmanoglu', 'Selma Hacıosmanoğlu', 'writer', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3'),
  ('sevda-kusun-kanadinda', 'publisher-alp-emre-oduncu', 'Alp Emre Oduncu', 'writer', NULL, 'https://www.trt1.com.tr/diziler/sevda-kusun-kanadinda/bolum/3')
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
