-- Partial episode inventories. Historical broadcast runs extend beyond the documented counts.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sakinler-apartmani', 'Sakinler Apartmanı', 1977, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1977-07-04/25', 'https://www.gastearsivi.com/gazete/milliyet2/1979-08-09/10', ARRAY[2], 'TRT 1'),
  ('zaman-mekan-makinesi', 'Zaman Mekân Makinesi', 1980, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16', 'https://www.gastearsivi.com/gazete/milliyet2/1980-07-12/8', ARRAY[3], 'TRT 1'),
  ('insanlik-hali-1991', 'İnsanlık Hali', 1991, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-01-06/14', 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/6/11/6', ARRAY[1], 'TRT 1'),
  ('is-istir', 'İş İştir', 1980, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/katalog/192/1980/8/20/7', 'https://www.gastearsivi.com/gazete/milliyet2/1980-05-03/8', ARRAY[1], 'TRT 1');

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
         'episodeCoverage', 'partial', 'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       CASE WHEN slug = 'sakinler-apartmani' AND season = 1 AND number = 2 THEN 'Eşref Hurşit’e Karşı' ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('sakinler-apartmani', 'publisher-yasar-guner', 'Yaşar Güner', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1977-07-04/25'),
  ('sakinler-apartmani', 'publisher-berkit-sayin', 'Berkit Sayın', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1977-07-04/25'),
  ('sakinler-apartmani', 'publisher-ayse-sonmez', 'Ayşe Sönmez', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1977-07-04/25'),
  ('sakinler-apartmani', 'publisher-melek-tarhan', 'Melek Tarhan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1977-07-04/25'),
  ('sakinler-apartmani', 'publisher-oskay-alpturk', 'Oskay Alptürk', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1977-07-04/25'),
  ('sakinler-apartmani', 'publisher-vasfi-uckan', 'Vasfi Uçkan', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1977-07-04/25'),
  ('zaman-mekan-makinesi', 'publisher-zihni-goktay', 'Zihni Göktay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-seden-kiziltunc', 'Seden Kızıltunç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-ersun-kazancel', 'Ersun Kazançel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-arzu-atalay', 'Arzu Atalay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-salih-sarikaya', 'Salih Sarıkaya', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-erhan-dilligil', 'Erhan Dilligil', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-ugurtan-atakan', 'Uğurtan Atakan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-tanju-tuncel', 'Tanju Tuncel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-seden-kiziltunc', 'Seden Kızıltunç', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-06-30/16'),
  ('zaman-mekan-makinesi', 'publisher-oskay-alpturk', 'Oskay Alptürk', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/11/26/4'),
  ('insanlik-hali-1991', 'publisher-ali-poyrazoglu', 'Ali Poyrazoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-21/5'),
  ('insanlik-hali-1991', 'publisher-bulent-kayabas', 'Bülent Kayabaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-21/5'),
  ('insanlik-hali-1991', 'tvmaze-137266', 'Ayşen Gruda', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-21/5'),
  ('insanlik-hali-1991', 'publisher-levent-kazak', 'Levent Kazak', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-21/5'),
  ('insanlik-hali-1991', 'publisher-kutay-gokturk', 'Kutay Göktürk', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-21/5'),
  ('insanlik-hali-1991', 'publisher-duygu-ankara', 'Duygu Ankara', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-21/5'),
  ('insanlik-hali-1991', 'tvmaze-138250', 'Zerrin Sümer', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-21/5'),
  ('insanlik-hali-1991', 'publisher-nilgun-belgun', 'Nilgün Belgün', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-10-21/5'),
  ('is-istir', 'publisher-erdogan-akduman', 'Erdoğan Akduman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1980/8/20/7'),
  ('is-istir', 'publisher-nuvit-ozdogru', 'Nüvit Özdoğru', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1980/8/20/7'),
  ('is-istir', 'publisher-namik-rasapasaoglu', 'Namık Rasapaşaoğlu', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1980/8/20/7'),
  ('is-istir', 'publisher-naci-celik-berksoy', 'Naci Çelik Berksoy', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1980/8/20/7'),
  ('is-istir', 'publisher-ahmet-soner', 'Ahmet Soner', 'writer', NULL, 'https://sinematek.tv/wp-content/uploads/2015/01/Gelisim_Sinema_05.pdf#page=20')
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
