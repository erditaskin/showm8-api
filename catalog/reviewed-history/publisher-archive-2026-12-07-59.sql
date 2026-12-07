-- TRT 1 archive review. Additional credits: https://www.sinematurk.com/film/8424-yuvadan-bir-kus-uctu
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yuvadan-bir-kus-uctu', 'Yuvadan Bir Kuş Uçtu', 2003, 'Drama', 'drama', 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html', 'https://pro.imdb.com/title/tt6204256/', ARRAY[4], 'TRT 1');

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
  ('yuvadan-bir-kus-uctu', 'tvmaze-98160', 'Levent Ülgen', 'actor', 'İbrahim', 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'tvmaze-169572', 'Tülay Günal', 'actor', 'Sevgül', 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-adviye-ozturk', 'Adviye Öztürk', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-beyhan-saran', 'Beyhan Saran', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-ergun-ucucu', 'Ergün Uçucu', 'actor', 'Taksici', 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-tomris-cetinel', 'Tomris Çetinel', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-ali-hurol', 'Ali Hürol', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'tvmaze-152102', 'Lale Başar', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-nusret-senay', 'Nusret Şenay', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'tvmaze-136514', 'Ali İpin', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-zeynep-hurol', 'Zeynep Hürol', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-yener-turan', 'Yener Turan', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'tvmaze-189496', 'Ebru Nil Aydın', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-filiz-yigitbasi', 'Filiz Yiğitbaşı', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'tvmaze-138242', 'Mehmet Ali Nuroğlu', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-ozge-yildirim', 'Özge Yıldırım', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-ozgul-sagdic', 'Özgül Sağdıç', 'actor', 'Ayşe', 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'tvmaze-190889', 'Erdal Cindoruk', 'actor', 'Recep', 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-sabri-arafatoglu', 'Sabri Arafatoğlu', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-mithat-erdemli', 'Mithat Erdemli', 'actor', 'Psikiyatr', 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-zafer-gullu', 'Zafer Güllü', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-murat-inal', 'Murat İnal', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-serhat-tatar', 'Serhat Tatar', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-basak-ozel', 'Başak Özel', 'actor', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-samet-polat', 'Samet Polat', 'director', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-isil-ozgenturk', 'Işıl Özgentürk', 'writer', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html'),
  ('yuvadan-bir-kus-uctu', 'publisher-kemal-basar', 'Kemal Başar', 'writer', NULL, 'https://www.yenisafak.com/arsiv/2003/eylul/24/televizyon.html')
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
