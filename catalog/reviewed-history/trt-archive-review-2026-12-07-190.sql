-- Yarı Şaka Yarı Ciddi: thirteen commissioned episodes plus the documented three-episode extension.
-- Finale: https://www.gastearsivi.com/gazete/milliyet2/1989-12-22/17
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yari-saka-yari-ciddi', 'Yarı Şaka Yarı Ciddi', 1989, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-05-22/11', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-08-13/11', ARRAY[16], 'TRT 1'),
  ('kibrista-vurusanlar', 'Kıbrıs’ta Vuruşanlar', 1988, 'Drama', 'drama', 'https://dergipark.org.tr/en/download/article-file/1163272#page=8', 'https://i-rep.emu.edu.tr/server/api/core/bitstreams/445a989a-2f84-48aa-80e7-ce415c52bd19/content#page=24', ARRAY[5], 'TRT 1');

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
  ('yari-saka-yari-ciddi', 'publisher-tulug-cizgen', 'Tuluğ Çizgen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-05-22/11'),
  ('yari-saka-yari-ciddi', 'publisher-nurhan-damcioglu', 'Nurhan Damcıoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-05-22/11'),
  ('yari-saka-yari-ciddi', 'publisher-ersun-kazancel', 'Ersun Kazançel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-05-22/11'),
  ('yari-saka-yari-ciddi', 'publisher-samim-deger', 'Samim Değer', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-05-22/11'),
  ('yari-saka-yari-ciddi', 'publisher-kandemir-konduk', 'Kandemir Konduk', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-05-22/11'),
  ('kibrista-vurusanlar', 'publisher-osman-yagmurdereli', 'Osman Yağmurdereli', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-bahar-oztan', 'Bahar Öztan', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-yasar-alptekin', 'Yaşar Alptekin', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'tvmaze-139166', 'Neslihan Acar', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-mesut-cakarli', 'Mesut Çakarlı', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-engin-inal', 'Engin İnal', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-salih-kirmizi', 'Salih Kırmızı', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-baki-tamer', 'Baki Tamer', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'tvmaze-413846', 'Bülent Polat', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-dundar-aydinli', 'Dündar Aydınlı', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-murat-soydan', 'Murat Soydan', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'tvmaze-190302', 'Filiz Taçbaş', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-yildirim-gencer', 'Yıldırım Gencer', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-mine-sun', 'Mine Sun', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-selahattin-firat', 'Selahattin Fırat', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', NULL, 'https://www.yesilcamevi.com/index.php?topic=28945.0'),
  ('kibrista-vurusanlar', 'publisher-yucel-ucanoglu', 'Yücel Uçanoğlu', 'director', NULL, 'https://dergipark.org.tr/en/download/article-file/1163272#page=8'),
  ('kibrista-vurusanlar', 'publisher-mehmet-aydin', 'Mehmet Aydın', 'writer', NULL, 'https://dergipark.org.tr/en/download/article-file/1163272#page=8')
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
