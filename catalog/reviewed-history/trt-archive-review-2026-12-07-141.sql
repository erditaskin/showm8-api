-- Four TRT series verified against original schedules and broadcaster archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('gonul-dostlari', 'Gönül Dostları', 1987, 'Drama', 'drama', 'https://www.youtube.com/watch?v=uLPTyVXTh48', 'https://www.youtube.com/watch?v=0_h8ll4lwnY', ARRAY[6], 'TRT 1'),
  ('saat-sabahin-dokuzu', 'Saat Sabahın Dokuzu', 1987, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4', 'https://almanliseliler.org/files/65c66a32-e008-41e6-834f-3ec2dcdb9342.pdf#page=239', ARRAY[4], 'TRT 1'),
  ('elif-ana-ayse-kiz', 'Elif Ana Ayşe Kız', 1987, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4', ARRAY[4], 'TRT 1'),
  ('askin-gozu-kordur', 'Aşkın Gözü Kördür', 1987, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4', ARRAY[4], 'TRT 1');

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
  ('gonul-dostlari', 'publisher-fatma-girik', 'Fatma Girik', 'actor', 'Yıldız Öğretmen', 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-tamer-yigit', 'Tamer Yiğit', 'actor', NULL, 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-bahadir-tok', 'Bahadır Tok', 'actor', NULL, 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-sevinc-erol', 'Sevinç Erol', 'actor', NULL, 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-gunay-girik', 'Günay Girik', 'actor', NULL, 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-sema-peker', 'Sema Peker', 'actor', NULL, 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-mine-baysan', 'Mine Baysan', 'actor', NULL, 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-memduh-un', 'Memduh Ün', 'director', NULL, 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-memduh-un', 'Memduh Ün', 'writer', NULL, 'https://www.youtube.com/watch?v=uLPTyVXTh48'),
  ('gonul-dostlari', 'publisher-sabahat-emir', 'Sabahat Emir', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-02-02/14'),
  ('saat-sabahin-dokuzu', 'tvmaze-214675', 'Sadri Alışık', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-meral-oguz', 'Meral Oğuz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-mubeccel-vardar', 'Mübeccel Vardar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-yalcin-gulhan', 'Yalçın Gülhan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-kamran-yuce', 'Kâmran Yüce', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-erol-tezeren', 'Erol Tezeren', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-goksel-kortay', 'Göksel Kortay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-yuksel-gozen', 'Yüksel Gözen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-tufan-bahadir', 'Tufan Bahadır', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-osman-alyanak', 'Osman Alyanak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-muge-tezman', 'Müge Tezman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'tvmaze-310375', 'Osman Wöber', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-mefharet-atalay', 'Mefharet Atalay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-yadigar-ejder', 'Yadigâr Ejder', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-zehra-solmazer', 'Zehra Solmazer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-erol-sen', 'Erol Şen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-gul-yalaz', 'Gül Yalaz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-muhtesem-durukan', 'Muhteşem Durukan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'tvmaze-310374', 'İsmail İncekara', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-orhan-aksoy', 'Orhan Aksoy', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('saat-sabahin-dokuzu', 'publisher-orhan-aksoy', 'Orhan Aksoy', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1987/2/1/4'),
  ('elif-ana-ayse-kiz', 'tvmaze-387788', 'Selma Güneri', 'actor', 'Elif', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('elif-ana-ayse-kiz', 'publisher-canan-kurtay', 'Canan Kurtay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('elif-ana-ayse-kiz', 'publisher-atilla-yigit', 'Atilla Yiğit', 'actor', 'Oğuz', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('elif-ana-ayse-kiz', 'tvmaze-134636', 'Avni Yalçın', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('elif-ana-ayse-kiz', 'publisher-suna-keskin', 'Suna Keskin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('elif-ana-ayse-kiz', 'publisher-haluk-kurtoglu', 'Haluk Kurtoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('elif-ana-ayse-kiz', 'publisher-tomris-oguzalp', 'Tomris Oğuzalp', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('elif-ana-ayse-kiz', 'publisher-bilge-olgac', 'Bilge Olgaç', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('elif-ana-ayse-kiz', 'publisher-bilge-olgac', 'Bilge Olgaç', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-01-05/15'),
  ('askin-gozu-kordur', 'publisher-alev-sezer', 'Alev Sezer', 'actor', 'Selim', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-leman-cidamli', 'Leman Çıdamlı', 'actor', 'Hayat', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-sadettin-erbil', 'Sadettin Erbil', 'actor', 'Temel Reis', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-esra-bora', 'Esra Bora', 'actor', 'Handan', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-aslan-altin', 'Aslan Altın', 'actor', 'Ayhan', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-nil-unal', 'Nil Ünal', 'actor', 'Nalan', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-semsi-inkaya', 'Şemsi İnkaya', 'actor', 'Osman', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-rukiye-gorec', 'Rukiye Göreç', 'actor', 'Fatma', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-ali-sen', 'Ali Şen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-ihsan-baysal', 'İhsan Baysal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-nevzat-acikgoz', 'Nevzat Açıkgöz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-baykal-kent', 'Baykal Kent', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-ersun-kazancel', 'Ersun Kazançel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-sirri-elitas', 'Sırrı Elitaş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-orhan-ercin', 'Orhan Erçin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-nuri-tug', 'Nuri Tuğ', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-ozlem-guveli', 'Özlem Güveli', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-ozdemir-birsel', 'Özdemir Birsel', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-nejat-saydam', 'Nejat Saydam', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-ozdemir-birsel', 'Özdemir Birsel', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4'),
  ('askin-gozu-kordur', 'publisher-nejat-saydam', 'Nejat Saydam', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/2/5/4')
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
