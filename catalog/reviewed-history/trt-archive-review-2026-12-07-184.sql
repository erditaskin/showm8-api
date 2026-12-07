-- 1991 TRT broadcasts. Çiçekler Açmak İster was produced in 1990.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('can-teyze', 'Can Teyze', 1991, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4', 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/7/8/6', ARRAY[13], 'TRT 1'),
  ('cicekler-acmak-ister', 'Çiçekler Açmak İster', 1991, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-06-09/32', 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi', ARRAY[4], 'TRT 1');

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
  ('can-teyze', 'publisher-nisa-serezli', 'Nisa Serezli', 'actor', 'Can Teyze', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4'),
  ('can-teyze', 'tvmaze-137230', 'Sezai Altekin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4'),
  ('can-teyze', 'publisher-oya-altekin', 'Oya Altekin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4'),
  ('can-teyze', 'publisher-ugur-kivilcim', 'Uğur Kıvılcım', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4'),
  ('can-teyze', 'publisher-ozgur-yelence', 'Özgür Yelence', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4'),
  ('can-teyze', 'tvmaze-464896', 'Buket Dereoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4'),
  ('can-teyze', 'publisher-sabriye-kara', 'Sabriye Kara', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4'),
  ('can-teyze', 'publisher-yalcin-yelence', 'Yalçın Yelence', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-21/4'),
  ('cicekler-acmak-ister', 'publisher-efkan-efekan', 'Efkan Efekan', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'tvmaze-142229', 'Müge Akyamaç', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-guzin-ozyagcilar', 'Güzin Özyağcılar', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-volkan-koksal', 'Volkan Köksal', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-orcun-sonat', 'Orçun Sonat', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-muruvvet-sezerel', 'Mürüvvet Sezerel', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-sercan-ugurlu', 'Sercan Uğurlu', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-pinar-eser', 'Pınar Eser', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'tvmaze-101025', 'Burçin Terzioğlu', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-asiye-zeybek', 'Asiye Zeybek', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-akin-tunc', 'Akın Tunç', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-funda-birtek', 'Funda Birtek', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-onur-koksal', 'Onur Köksal', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-serpil-ugurlu', 'Serpil Uğurlu', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-oktay-sozbir', 'Oktay Sözbir', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-macit-flordun', 'Macit Flordun', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-mustafa-yavuz', 'Mustafa Yavuz', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-ali-orhan-dagdelen', 'Ali Orhan Dağdelen', 'writer', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-salih-diriklik', 'Salih Diriklik', 'writer', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('cicekler-acmak-ister', 'publisher-salih-diriklik', 'Salih Diriklik', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/6/5/6')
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
