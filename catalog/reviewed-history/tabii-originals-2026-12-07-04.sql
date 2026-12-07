-- First seasons listed on the tabii title pages on 7 December 2026.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('universdeli', 'Üniversdeli', 2023, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/155619', 'https://www.tabii.com/tr/detail/155619', ARRAY[10]),
  ('askimiz-yeter', 'Aşkımız Yeter', 2023, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/154480', 'https://www.tabii.com/tr/detail/154480', ARRAY[10,10]),
  ('dayton', 'Dayton', 2023, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/155427', 'https://www.tabii.com/tr/detail/155427', ARRAY[6]),
  ('1973-biltmore-oteli-cinayeti', '1973 Biltmore Oteli Cinayeti', 2023, 'Suç', 'crime', 'https://www.tabii.com/tr/detail/155699', 'https://www.tabii.com/tr/detail/155699', ARRAY[6]),
  ('serhat', 'Serhat', 2023, 'Aksiyon', 'action', 'https://www.tabii.com/tr/detail/155817', 'https://www.tabii.com/tr/detail/155817', ARRAY[10]);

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
       CASE WHEN slug = 'universdeli' THEN (ARRAY['Biz Öğrenciyiz', 'Sürpriz Parti', 'Bizim Zamanımızda', '2043', 'Sokak Köpekleri', 'Performans Sanatları', 'Ürkünç Bebek', 'Bir Tuş Uzağında', 'Kendin Yap', 'Yeni Kurallar'])[number] ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('universdeli', 'tvmaze-377710', 'Batuhan Sert', 'actor', NULL, 'https://www.tabii.com/tr/detail/155619'),
  ('universdeli', 'publisher-taha-bora-elkoca', 'Taha Bora Elkoca', 'actor', NULL, 'https://www.tabii.com/tr/detail/155619'),
  ('universdeli', 'publisher-ozan-yigit', 'Ozan Yiğit', 'actor', NULL, 'https://www.tabii.com/tr/detail/155619'),
  ('universdeli', 'tvmaze-209874', 'Cemrehan Karakaş', 'actor', NULL, 'https://www.tabii.com/tr/detail/155619'),
  ('universdeli', 'tvmaze-190300', 'Gül Onat', 'actor', NULL, 'https://www.tabii.com/tr/detail/155619'),
  ('universdeli', 'publisher-alphan-dikmen', 'Alphan Dikmen', 'director', NULL, 'https://www.tabii.com/tr/detail/155619'),
  ('universdeli', 'publisher-alphan-dikmen', 'Alphan Dikmen', 'writer', NULL, 'https://www.tabii.com/tr/detail/155619'),
  ('universdeli', 'publisher-basak-angigun', 'Başak Angigün', 'writer', NULL, 'https://www.tabii.com/tr/detail/155619'),
  ('askimiz-yeter', 'tvmaze-139451', 'Ümit İbrahim Kantarcılar', 'actor', 'Cenk', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'tvmaze-462161', 'Berna Koraltürk', 'actor', 'Ecem', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'tvmaze-387784', 'Aras Şenol', 'actor', 'Levent', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'publisher-nursena-yilmaz', 'Nursena Yılmaz', 'actor', 'Derin', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'publisher-selda-ozbek', 'Selda Özbek', 'actor', 'Ahu', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'publisher-nasit-ozcan', 'Naşit Özcan', 'actor', 'Tekin', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'publisher-kenan-demirok', 'Kenan Demirok', 'actor', 'Sabri Dede', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'tvmaze-134341', 'Okan Selvi', 'actor', 'Nazmi Dayı', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'publisher-hasan-arslangiray', 'Hasan Arslangiray', 'actor', 'Seyfi', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'publisher-irmak-yapici', 'Irmak Yapıcı', 'actor', 'Hediye', 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'wikidata-q116586864', 'Günay Günaydın', 'director', NULL, 'https://www.tabii.com/tr/detail/154480'),
  ('askimiz-yeter', 'publisher-ali-alper-erze', 'Ali Alper Erze', 'writer', NULL, 'https://www.tabii.com/tr/detail/154480'),
  ('dayton', 'tvmaze-152108', 'Okday Korunan', 'actor', NULL, 'https://www.tabii.com/tr/detail/155427'),
  ('dayton', 'tvmaze-186321', 'Şehsuvar Aktaş', 'actor', NULL, 'https://www.tabii.com/tr/detail/155427'),
  ('dayton', 'tvmaze-137240', 'Başak Daşman', 'actor', NULL, 'https://www.tabii.com/tr/detail/155427'),
  ('dayton', 'tvmaze-192052', 'Mehmet Bilge Aslan', 'actor', NULL, 'https://www.tabii.com/tr/detail/155427'),
  ('dayton', 'publisher-basak-soysal', 'Başak Soysal', 'director', NULL, 'https://www.tabii.com/tr/detail/155427'),
  ('dayton', 'publisher-umit-cihan-canpolat', 'Ümit Cihan Canpolat', 'writer', NULL, 'https://www.tabii.com/tr/detail/155427'),
  ('dayton', 'publisher-rabia-bozkurt', 'Rabia Bozkurt', 'writer', NULL, 'https://www.tabii.com/tr/detail/155427'),
  ('1973-biltmore-oteli-cinayeti', 'publisher-caner-kurtaran', 'Caner Kurtaran', 'actor', NULL, 'https://www.tabii.com/tr/detail/155699'),
  ('1973-biltmore-oteli-cinayeti', 'tvmaze-151473', 'Burak Sevinç', 'actor', NULL, 'https://www.tabii.com/tr/detail/155699'),
  ('1973-biltmore-oteli-cinayeti', 'tvmaze-138224', 'Teoman Kumbaracıbaşı', 'actor', NULL, 'https://www.tabii.com/tr/detail/155699'),
  ('1973-biltmore-oteli-cinayeti', 'tvmaze-126321', 'Oya Unustası', 'actor', NULL, 'https://www.tabii.com/tr/detail/155699'),
  ('1973-biltmore-oteli-cinayeti', 'publisher-sevki-es', 'Şevki Es', 'director', NULL, 'https://www.tabii.com/tr/detail/155699'),
  ('1973-biltmore-oteli-cinayeti', 'publisher-cuneyt-aysan', 'Cüneyt Aysan', 'writer', NULL, 'https://www.trt.net.tr/tabii/1973-biltmore-oteli-cinayeti-dizisinin-tum-bolumleri-tabiide-26254171'),
  ('1973-biltmore-oteli-cinayeti', 'publisher-mustafa-cevik', 'Mustafa Çevik', 'writer', NULL, 'https://www.trt.net.tr/tabii/1973-biltmore-oteli-cinayeti-dizisinin-tum-bolumleri-tabiide-26254171'),
  ('1973-biltmore-oteli-cinayeti', 'publisher-ibrahim-altay', 'İbrahim Altay', 'writer', NULL, 'https://www.trt.net.tr/tabii/1973-biltmore-oteli-cinayeti-dizisinin-tum-bolumleri-tabiide-26254171'),
  ('serhat', 'tvmaze-209332', 'Tamer Karadağlı', 'actor', 'Serhat', 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'publisher-nefise-karatay', 'Nefise Karatay', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'tvmaze-137285', 'Demir Karahan', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'tvmaze-209334', 'Volkan Severcan', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'publisher-alptekin-serdengecti', 'Alptekin Serdengeçti', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'tvmaze-137614', 'Ergün Demir', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'publisher-didem-bugday', 'Didem Buğday', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'publisher-salman-atas', 'Salman Ataş', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'publisher-emre-kaya', 'Emre Kaya', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'publisher-tutku-topac', 'Tutku Topaç', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'publisher-mert-ozbek', 'Mert Özbek', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'tvmaze-381505', 'Burcu Karakaya', 'actor', NULL, 'https://www.tabii.com/tr/detail/155817'),
  ('serhat', 'publisher-bora-tekay', 'Bora Tekay', 'director', NULL, 'https://www.trt.net.tr/tabii/aksiyon-dolu-bir-mucadele-serhat-dizisinin-tum-bolumleri-tabiide-30623436'),
  ('serhat', 'publisher-haluk-ozenc', 'Haluk Özenç', 'writer', NULL, 'https://www.trt.net.tr/tabii/aksiyon-dolu-bir-mucadele-serhat-dizisinin-tum-bolumleri-tabiide-30623436')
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
