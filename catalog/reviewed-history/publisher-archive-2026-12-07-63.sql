-- TRT 1 broadcasts with documented cast and writing credits. Episode totals remain unverified.
-- Canım Kocacığım production plan and writing credits: https://www.yenisafak.com/arsiv/2002/agustos/08/televizyon.html
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('canim-kocacigim', 'Canım Kocacığım', 2002, 'Drama', 'drama', 'https://www.sinemalar.com/film/30260/canim-kocacigim', 'https://egazete.cumhuriyet.com.tr/katalog/192/2002/9/30/16', ARRAY[0], 'TRT 1'),
  ('iki-oda-bir-sinan', 'İki Oda Bir Sinan', 2002, 'Komedi', 'comedy', 'https://sineevren.com/film/8196-iki-oda-bir-sinan', 'https://pazarlamailetisimiokulu.com/kadro/dr-nedim-saban/', ARRAY[0], 'TRT 1');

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
  ('canim-kocacigim', 'tvmaze-221622', 'Memet Ali Alabora', 'actor', 'Can Berke', 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'tvmaze-187640', 'Sanem Çelik', 'actor', 'Banu', 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'tvmaze-182060', 'Betül Arım', 'actor', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'publisher-ercument-balakoglu', 'Ercüment Balakoğlu', 'actor', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'publisher-evrim-akin', 'Evrim Akın', 'actor', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'publisher-sukran-gungor', 'Şükran Güngör', 'actor', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'tvmaze-413846', 'Bülent Polat', 'actor', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'publisher-erden-kiral', 'Erden Kıral', 'director', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'publisher-hakan-gurtop', 'Hakan Gürtop', 'director', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'publisher-gul-abus-semerci', 'Gül Abus Semerci', 'writer', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('canim-kocacigim', 'publisher-ayhan-aybek', 'Ayhan Aybek', 'writer', NULL, 'https://www.sinemalar.com/film/30260/canim-kocacigim'),
  ('iki-oda-bir-sinan', 'tvmaze-138073', 'Tardu Flordun', 'actor', 'Kerem', 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'tvmaze-139456', 'İnci Türkay', 'actor', 'Aslı', 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'tvmaze-417758', 'Settar Tanrıöğen', 'actor', 'Ali Cengiz', 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-nedim-saban', 'Nedim Saban', 'actor', 'Sinan', 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-nazli-tosunoglu', 'Nazlı Tosunoğlu', 'actor', NULL, 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-serhat-arslan', 'Serhat Arslan', 'actor', NULL, 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-ruyam-oluncay', 'Rüyam Olunçay', 'actor', NULL, 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-sibel-baris', 'Sibel Barış', 'actor', 'Dansöz', 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-zafer-onen', 'Zafer Önen', 'actor', NULL, 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-tevfik-gelenbe', 'Tevfik Gelenbe', 'actor', NULL, 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'tvmaze-182509', 'Serhan Arslan', 'actor', NULL, 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-burak-akkul', 'Burak Akkul', 'writer', NULL, 'https://sineevren.com/film/8196-iki-oda-bir-sinan'),
  ('iki-oda-bir-sinan', 'publisher-murat-disli', 'Murat Dişli', 'writer', NULL, 'https://sineevren.com/film/8196-iki-oda-bir-sinan')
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
