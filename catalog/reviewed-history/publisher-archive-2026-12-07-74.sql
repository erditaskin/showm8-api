-- Show TV archive review. Deli Dolu uses the contemporary report of sixteen completed episodes. Mirasyediler uses the 1996 broadcast year and seventeen episodes.
-- Supplementary credits: https://www.sinemalar.com/film/8525/mirasyediler
-- https://turkipedia.com/Mirasyediler_%28dizi%29
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('deli-dolu-1992', 'Deli Dolu', 1992, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94', 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/7/4/10', ARRAY[16], 'Show TV'),
  ('mirasyediler', 'Mirasyediler', 1996, 'Komedi', 'comedy', 'https://sineevren.com/film/7615-mirasyediler', 'https://sinematurkiye.com/dizi/mirasyediler', ARRAY[17], 'Show TV');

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
  ('deli-dolu-1992', 'tvmaze-137912', 'Peker Açıkalın', 'actor', 'Peker', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('deli-dolu-1992', 'tvmaze-378816', 'Nilüfer Açıkalın', 'actor', 'Nilüfer', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('deli-dolu-1992', 'publisher-ayla-algan', 'Ayla Algan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('deli-dolu-1992', 'publisher-ayla-baki', 'Ayla Baki', 'actor', 'Ahu', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('deli-dolu-1992', 'publisher-tuna-orhan', 'Tuna Orhan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('deli-dolu-1992', 'publisher-osman-cavci', 'Osman Cavcı', 'actor', 'Osman', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('deli-dolu-1992', 'publisher-gulsun-soydan', 'Gülsün Soydan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('deli-dolu-1992', 'publisher-riza-baloglu', 'Rıza Baloğlu', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('deli-dolu-1992', 'publisher-sedat-bilgin', 'Sedat Bilgin', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-05-23/94'),
  ('mirasyediler', 'publisher-goksel-arsoy', 'Göksel Arsoy', 'actor', 'Sedat Çelik', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'tvmaze-214668', 'Açelya Akkoyun', 'actor', 'Belgin Çelik', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-yalcin-dumer', 'Yalçın Dümer', 'actor', 'Metin', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-tarik-tarcan', 'Tarık Tarcan', 'actor', 'Tarık', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-kemal-seden', 'Kemal Seden', 'actor', 'Kemal Çelik', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'tvmaze-134662', 'Murat Parasayar', 'actor', 'Tanju Çelik', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-kerim-tekin', 'Kerim Tekin', 'actor', 'Teoman Çelik', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'tvmaze-190883', 'İpek Tuzcuoğlu', 'actor', 'Semra', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', 'Ayten', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'tvmaze-138789', 'Ece Uslu', 'actor', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-muge-oruckaptan', 'Müge Oruçkaptan', 'actor', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-tomris-oguzalp', 'Tomris Oğuzalp', 'actor', 'Zehra', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-suzan-avci', 'Suzan Avcı', 'actor', 'Melahat', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'tvmaze-211225', 'İclal Aydın', 'actor', 'Ayla', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-muge-arda', 'Müge Arda', 'actor', 'Roberta', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-hilal-aslangiray', 'Hilal Aslangiray', 'actor', 'Hilal', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-nefise-karatay', 'Nefise Karatay', 'actor', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-yeliz-tozan', 'Yeliz Tozan', 'actor', 'Yeliz', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-goksel-kortay', 'Göksel Kortay', 'actor', 'Necla', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-mustafa-suphi-baltaci', 'Mustafa Suphi Baltacı', 'actor', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-ulku-ulker', 'Ülkü Ülker', 'actor', 'Naime', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-can-basak', 'Can Başak', 'actor', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'tvmaze-166067', 'Menderes Samancılar', 'actor', 'Tayfur', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-efgan-efekan', 'Efgan Efekan', 'actor', 'Eftal', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-yusuf-cetin', 'Yusuf Çetin', 'actor', 'Feyzullah', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'tvmaze-320861', 'Bedia Ener', 'actor', 'Firdevs', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-ekrem-dumer', 'Ekrem Dümer', 'actor', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-itri-kosar', 'Itri Koşar', 'actor', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-harika-ozovali', 'Harika Özovalı', 'actor', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-osman-f-seden', 'Osman F. Seden', 'actor', 'Hâkim', 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-osman-f-seden', 'Osman F. Seden', 'director', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-rebahat-baltaci', 'Rebahat Baltacı', 'director', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-nuran-devres', 'Nuran Devres', 'writer', NULL, 'https://sineevren.com/film/7615-mirasyediler'),
  ('mirasyediler', 'publisher-osman-f-seden', 'Osman F. Seden', 'writer', NULL, 'https://sineevren.com/film/7615-mirasyediler')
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
