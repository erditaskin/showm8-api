-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('koroglu-1991', 'Köroğlu', 1991, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-04-21/12', ARRAY[10], 'TRT 1'),
  ('yalnizlar-1991', 'Yalnızlar', 1991, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6', ARRAY[9], 'TRT 2'),
  ('aile-baglari-1991', 'Aile Bağları', 1991, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45', 'https://www.sinematurk.com/film/7441-aile-baglari', ARRAY[7], 'TRT 1'),
  ('baska-olur-agalarin-dugunu', 'Başka Olur Ağaların Düğünü', 1990, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52', 'https://www.trtbelgesel.com/webimage/image/TRT%20BELGESEL%20G%C3%9CNLER%C4%B0%20KATALOGU.pdf#page=55', ARRAY[4], 'TRT 1');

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
  ('koroglu-1991', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', 'Köroğlu', 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-melike-zobu', 'Melike Zobu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-cetin-oner', 'Çetin Öner', 'actor', 'Seyis Yusuf', 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', 'Bolu Beyi', 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-kaya-akarsu', 'Kaya Akarsu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-koray-ergun', 'Koray Ergün', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-oktar-durukan', 'Oktar Durukan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-erol-tezeren', 'Erol Tezeren', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-mecit-yavuz', 'Mecit Yavuz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-nesrin-akkoc', 'Nesrin Akkoç', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-hikmet-tasdemir', 'Hikmet Taşdemir', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-sonmez-yikilmaz', 'Sönmez Yıkılmaz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-suhan-baydar', 'Sühan Baydar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-kutay-kokturk', 'Kutay Köktürk', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-mustafa-arsel', 'Mustafa Arsel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-huseyin-taskin', 'Hüseyin Taşkın', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('koroglu-1991', 'publisher-tufan-guner', 'Tufan Güner', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1991/4/22/6'),
  ('yalnizlar-1991', 'publisher-murat-onuk', 'Murat Onuk', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('yalnizlar-1991', 'publisher-gulay-ertok', 'Gülay Ertok', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('yalnizlar-1991', 'publisher-yusuf-azuz', 'Yusuf Azuz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('yalnizlar-1991', 'publisher-siva-gerede', 'Şiva Gerede', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('yalnizlar-1991', 'publisher-salih-kirmizi', 'Salih Kırmızı', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('yalnizlar-1991', 'publisher-julide-kural', 'Jülide Kural', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('yalnizlar-1991', 'tvmaze-133859', 'Mustafa Avkıran', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('yalnizlar-1991', 'publisher-tuncer-baytok', 'Tuncer Baytok', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('yalnizlar-1991', 'publisher-erhan-bener', 'Erhan Bener', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/1/4/6'),
  ('aile-baglari-1991', 'publisher-meral-zeren', 'Meral Zeren', 'actor', 'Selma', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-mahmut-hekimoglu', 'Mahmut Hekimoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-asuman-arsan', 'Asuman Arsan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-nihan-karademirli', 'Nihan Karademirli', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-ertug-ilhan', 'Ertuğ İlhan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-ruya-tunali', 'Rüya Tunalı', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-duygu-ankara', 'Duygu Ankara', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-kutay-kokturk', 'Kutay Köktürk', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-nurhan-nur', 'Nurhan Nur', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-adil-daldal', 'Adil Daldal', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('aile-baglari-1991', 'publisher-sabahat-emir', 'Sabahat Emir', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-07-01/45'),
  ('baska-olur-agalarin-dugunu', 'tvmaze-139008', 'Mehmet Aslantuğ', 'actor', 'Murat', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52'),
  ('baska-olur-agalarin-dugunu', 'publisher-seren-serengil', 'Seren Serengil', 'actor', 'Menekşe', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52'),
  ('baska-olur-agalarin-dugunu', 'publisher-erol-tas', 'Erol Taş', 'actor', 'Hüseyin Ağa', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52'),
  ('baska-olur-agalarin-dugunu', 'publisher-huseyin-baradan', 'Hüseyin Baradan', 'actor', 'Osman Ağa', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52'),
  ('baska-olur-agalarin-dugunu', 'publisher-nurhan-nur', 'Nurhan Nur', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52'),
  ('baska-olur-agalarin-dugunu', 'publisher-huseyin-peyda', 'Hüseyin Peyda', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52'),
  ('baska-olur-agalarin-dugunu', 'publisher-fatih-arslan', 'Fatih Arslan', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52'),
  ('baska-olur-agalarin-dugunu', 'publisher-fatih-arslan', 'Fatih Arslan', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-05-06/52')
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
