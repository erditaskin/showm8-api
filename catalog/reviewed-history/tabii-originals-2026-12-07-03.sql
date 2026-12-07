-- First seasons listed on the tabii title pages on 7 December 2026.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('modern-dogu-masallari', 'Modern Doğu Masalları', 2023, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/154596', 'https://www.tabii.com/tr/detail/154596', ARRAY[8]),
  ('yardimci-oyuncu', 'Yardımcı Oyuncu', 2023, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/155479', 'https://www.tabii.com/tr/detail/155479', ARRAY[10]),
  ('organizasyon-bizim-isimiz', 'Organizasyon Bizim İşimiz', 2023, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/154660', 'https://www.tabii.com/tr/detail/154660', ARRAY[10]),
  ('sanzelize-dugun-salonu', 'Şanzelize Düğün Salonu', 2023, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/155752', 'https://www.tabii.com/tr/detail/155752', ARRAY[8]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed tabii identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', 'tabii',
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       CASE WHEN slug = 'modern-dogu-masallari' THEN (ARRAY['Kardeş Çekişmesi', 'Uçurum', 'Yılanlar Uyandı', 'Bir Şartla', 'Demirci Ustası', 'Pişmanlık', 'Hesaplaşma', 'Vasiyet'])[number] WHEN slug = 'yardimci-oyuncu' THEN (ARRAY['Kendi Ayakları Üstünde', 'Patlama', 'Gizli Yetenek', 'Romeo', 'Kısa Devre', 'Kulak Misafiri', 'Hayat Televizyonu Taklit Eder', 'Yedek Oyuncu', 'Konuşuyor!', 'Şöhret Yolu'])[number] ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

-- His filmography credits both Avrupa Yakası and Jet Sosyete.
INSERT INTO catalog_identity_links (alias, person_id, source)
VALUES ('wikidata-q27949204', 'pilot-hakan-algul', 'https://www.beyazperde.com/sanatcilar/sanatci-423030/filmografi/')
ON CONFLICT (alias) DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('modern-dogu-masallari', 'tvmaze-167999', 'Feyyaz Duman', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'tvmaze-198890', 'Semih Ertürk', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-mehmet-atay', 'Mehmet Atay', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-yahya-samanci', 'Yahya Samancı', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-ali-asaf-elmas', 'Ali Asaf Elmas', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'tvmaze-154192', 'Caner Cindoruk', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'tvmaze-360463', 'Bertan Asllani', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'tvmaze-126317', 'Vildan Atasever', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'tvmaze-200607', 'Doğukan Polat', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'tvmaze-385881', 'Şeyma Peçe', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'tvmaze-135391', 'Beyti Engin', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-bade-arazli', 'Bade Arazlı', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-semsi-inkaya', 'Şemsi İnkaya', 'actor', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-yahya-samanci', 'Yahya Samancı', 'director', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-soner-caner', 'Soner Caner', 'director', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-ozan-uzunoglu', 'Ozan Uzunoğlu', 'director', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-ali-asaf-elmas', 'Ali Asaf Elmas', 'writer', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-ali-kara', 'Ali Kara', 'writer', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-teoman-gok', 'Teoman Gök', 'writer', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-seyma-yol-kara', 'Şeyma Yol Kara', 'writer', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('modern-dogu-masallari', 'publisher-mustafa-becit', 'Mustafa Becit', 'writer', NULL, 'https://www.tabii.com/tr/detail/154596'),
  ('yardimci-oyuncu', 'tvmaze-137354', 'Sercan Badur', 'actor', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'publisher-selin-hasar', 'Selin Hasar', 'actor', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'publisher-burak-can-dogan', 'Burak Can Doğan', 'actor', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'publisher-biran-tunca', 'Biran Tunca', 'actor', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'publisher-oyku-naz-altay', 'Öykü Naz Altay', 'actor', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'tvmaze-159806', 'Özge Gürel', 'actor', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'publisher-sacit-karabugday', 'Sacit Karabuğday', 'actor', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'publisher-emrah-agus', 'Emrah Aguş', 'actor', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'publisher-emrah-agus', 'Emrah Aguş', 'director', NULL, 'https://www.tabii.com/tr/detail/155479'),
  ('yardimci-oyuncu', 'publisher-niyazi-canbaz', 'Niyazi Canbaz', 'writer', NULL, 'https://www.trt.net.tr/tabii/yardimci-oyuncu-dizisinin-tum-bolumleri-tabiide-26713433'),
  ('yardimci-oyuncu', 'publisher-emrah-agus', 'Emrah Aguş', 'writer', NULL, 'https://www.trt.net.tr/tabii/yardimci-oyuncu-dizisinin-tum-bolumleri-tabiide-26713433'),
  ('yardimci-oyuncu', 'publisher-sacit-saribugday', 'Sacit Sarıbuğday', 'writer', NULL, 'https://www.trt.net.tr/tabii/yardimci-oyuncu-dizisinin-tum-bolumleri-tabiide-26713433'),
  ('organizasyon-bizim-isimiz', 'tvmaze-386439', 'Onur Buldu', 'actor', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'tvmaze-201861', 'Sarp Apak', 'actor', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'tvmaze-206074', 'Şinasi Yurtsever', 'actor', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'tvmaze-138243', 'Su Kutlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'tvmaze-138526', 'Yeliz Kuvancı', 'actor', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'wikidata-q6052251', 'Selçuk Aydemir', 'actor', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'publisher-onay-durgun', 'Onay Durgun', 'actor', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'publisher-onur-gokcek', 'Onur Gökçek', 'actor', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'wikidata-q6052251', 'Selçuk Aydemir', 'director', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'wikidata-q6052251', 'Selçuk Aydemir', 'writer', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'publisher-onay-durgun', 'Onay Durgun', 'writer', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('organizasyon-bizim-isimiz', 'publisher-onur-gokcek', 'Onur Gökçek', 'writer', NULL, 'https://www.tabii.com/tr/detail/154660'),
  ('sanzelize-dugun-salonu', 'publisher-halil-ibrahim-babur', 'Halil İbrahim Babür', 'actor', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'tvmaze-137344', 'Ezgi Eyüboğlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'tvmaze-386436', 'Sait Genay', 'actor', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'tvmaze-137989', 'Erdem Akakçe', 'actor', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'tvmaze-170618', 'Musab Ekici', 'actor', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'publisher-sedat-kalkavan', 'Sedat Kalkavan', 'actor', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'tvmaze-139227', 'Gözde Mutluer', 'actor', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'tvmaze-434110', 'Onur Gürçay', 'actor', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'publisher-osman-nail-dogan', 'Osman Nail Doğan', 'director', NULL, 'https://www.tabii.com/tr/detail/155752'),
  ('sanzelize-dugun-salonu', 'publisher-tarik-tufan', 'Tarık Tufan', 'writer', NULL, 'https://www.tabii.com/tr/detail/155752')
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
