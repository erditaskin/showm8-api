-- Released tabii and GAİN series reviewed on 7 December 2026.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('marnali', 'Marnalı', 2024, 'Suç', 'crime', 'https://www.tabii.com/tr/detail/426079/marnali', 'https://www.tabii.com/tr/detail/426079/marnali', ARRAY[10], 'tabii'),
  ('koyu-beyaz', 'Koyu Beyaz', 2023, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/154549/koyu-beyaz', 'https://www.tabii.com/tr/detail/154549/koyu-beyaz', ARRAY[8], 'tabii'),
  ('eyvah-ramazan-bey', 'Eyvah Ramazan Bey', 2023, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey', 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey', ARRAY[10,10], 'tabii'),
  ('aslinda-ozgursun', 'Aslında Özgürsün', 2022, 'Drama', 'drama', 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410', 'https://dizilah.com/show/aslinda-ozgursun?language=tr', ARRAY[8], 'GAİN'),
  ('ozelden-yuruyenler', 'Özelden Yürüyenler', 2021, 'Komedi', 'comedy', 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616', 'https://boxofficeturkiye.com/haber/gain-de-izleyebileceginiz-birbirinden-farkli-6-yerli-komedi-dizisi--3795', ARRAY[13,13], 'GAİN');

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
  ('marnali', 'tvmaze-138421', 'Gürkan Uygun', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'tvmaze-137940', 'Melike İpek Yalova', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'tvmaze-136996', 'Engin Benli', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'tvmaze-183240', 'Osman Albayrak', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'tvmaze-370575', 'Mert Doğan', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'tvmaze-136997', 'Kanbolat Görkem Arslan', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-elif-uslusoy', 'Elif Uslusoy', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-murat-gocmez', 'Murat Göçmez', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'tvmaze-385423', 'Değer Soysal Alp', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'tvmaze-335706', 'Berrin Arısoy', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-mustafa-vuran', 'Mustafa Vuran', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-dilek-hasircioglu', 'Dilek Hasırcıoğlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-latif-akgedik', 'Latif Akgedik', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-umut-acabuga', 'Umut Açabuğa', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-alaaddin-karadibak', 'Alaaddin Karadibak', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-ibrahim-dizlek', 'İbrahim Dizlek', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-yigit-yalkin', 'Yiğit Yalkın', 'actor', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'wikidata-q124416280', 'Doğan Ümit Karaca', 'director', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('marnali', 'publisher-yusuf-reha-alp', 'Yusuf Reha Alp', 'writer', NULL, 'https://www.tabii.com/tr/detail/426079/marnali'),
  ('koyu-beyaz', 'tvmaze-209870', 'Atakan Hoşgören', 'actor', NULL, 'https://www.tabii.com/tr/detail/154549/koyu-beyaz'),
  ('koyu-beyaz', 'publisher-atabik-mohsin', 'Atabik Mohsin', 'actor', NULL, 'https://www.tabii.com/tr/detail/154549/koyu-beyaz'),
  ('koyu-beyaz', 'tvmaze-501713', 'Merjem Siljak', 'actor', NULL, 'https://www.tabii.com/tr/detail/154549/koyu-beyaz'),
  ('koyu-beyaz', 'publisher-sueun-yoo', 'Sueun Yoo', 'actor', NULL, 'https://www.tabii.com/tr/detail/154549/koyu-beyaz'),
  ('koyu-beyaz', 'tvmaze-236057', 'Cemil Şahin', 'actor', NULL, 'https://www.tabii.com/tr/detail/154549/koyu-beyaz'),
  ('koyu-beyaz', 'publisher-bulent-isbilen', 'Bülent İşbilen', 'director', NULL, 'https://www.tabii.com/tr/detail/154549/koyu-beyaz'),
  ('koyu-beyaz', 'publisher-oktay-berber', 'Oktay Berber', 'writer', NULL, 'https://www.trt.net.tr/tabii/koyu-beyaz-dizisinin-tum-bolumleri-tabiide-27734489'),
  ('koyu-beyaz', 'publisher-yusuf-kot', 'Yusuf Kot', 'writer', NULL, 'https://www.trt.net.tr/tabii/koyu-beyaz-dizisinin-tum-bolumleri-tabiide-27734489'),
  ('koyu-beyaz', 'publisher-faruk-gunindi', 'Faruk Günindi', 'writer', NULL, 'https://www.trt.net.tr/tabii/koyu-beyaz-dizisinin-tum-bolumleri-tabiide-27734489'),
  ('eyvah-ramazan-bey', 'tvmaze-137235', 'Altan Erkekli', 'actor', 'Ramazan Emirzade', 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'tvmaze-181213', 'Murat Akkoyunlu', 'actor', 'Adem', 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'tvmaze-193585', 'Mehtap Bayri', 'actor', 'Havva', 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'publisher-bengi-idil-uras', 'Bengi İdil Uras', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'publisher-dilan-akturk', 'Dilan Aktürk', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'tvmaze-154209', 'Berk Yaygın', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'tvmaze-136222', 'Anıl Çelik', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'tvmaze-138062', 'Esin Gündoğdu', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'tvmaze-135389', 'Suat Sungur', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'tvmaze-136850', 'Nükhet Duru', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'publisher-burak-haktanir', 'Burak Haktanır', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'publisher-berat-efe-parlar', 'Berat Efe Parlar', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'publisher-damla-alibese', 'Damla Alibeşe', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'publisher-tutku-erten', 'Tutku Erten', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'publisher-talha-tosun', 'Talha Tosun', 'actor', NULL, 'https://www.tabii.com/tr/detail/155584/eyvah-ramazan-bey'),
  ('eyvah-ramazan-bey', 'publisher-huseyin-basarici', 'Hüseyin Başarıcı', 'director', NULL, 'https://www.youtube.com/watch?v=LEQoUSjGHCY'),
  ('eyvah-ramazan-bey', 'publisher-volkan-kapkin', 'Volkan Kapkın', 'director', NULL, 'https://www.youtube.com/watch?v=LEQoUSjGHCY'),
  ('eyvah-ramazan-bey', 'publisher-ayse-banu-basarici', 'Ayşe Banu Başarıcı', 'writer', NULL, 'https://www.trt.net.tr/tabii/eyvah-ramazan-bey-dizisinin-eglence-dolu-bolumleri-tabiide-29706935'),
  ('aslinda-ozgursun', 'tvmaze-113564', 'Deniz Çakır', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'tvmaze-101024', 'Bade İşçil', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'tvmaze-136226', 'Alican Yücesoy', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'tvmaze-137256', 'Burak Yamantürk', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'tvmaze-181665', 'Saygın Soysal', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'tvmaze-123022', 'Berk Cankat', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'tvmaze-135393', 'Ceren Taşcı', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'publisher-sergen-deveci', 'Sergen Deveci', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'tvmaze-190714', 'Perihan Savaş', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'tvmaze-137606', 'Zuhal Olcay', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'publisher-ali-kemal-guven', 'Ali Kemal Güven', 'director', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('aslinda-ozgursun', 'publisher-ali-kemal-guven', 'Ali Kemal Güven', 'writer', NULL, 'https://boxofficeturkiye.com/dizi/aslinda-ozgursun--1410'),
  ('ozelden-yuruyenler', 'publisher-nursena-yilmaz', 'Nursena Yılmaz', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616'),
  ('ozelden-yuruyenler', 'publisher-yigit-kalkavan', 'Yiğit Kalkavan', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616'),
  ('ozelden-yuruyenler', 'publisher-zeynep-parla', 'Zeynep Parla', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616'),
  ('ozelden-yuruyenler', 'publisher-diren-can-demir', 'Diren Can Demir', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616'),
  ('ozelden-yuruyenler', 'publisher-buse-karadeniz', 'Buse Karadeniz', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616'),
  ('ozelden-yuruyenler', 'publisher-ozgur-uysal', 'Özgür Uysal', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616'),
  ('ozelden-yuruyenler', 'publisher-hilal-sefkatli', 'Hilal Şefkatli', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616'),
  ('ozelden-yuruyenler', 'publisher-ersel-sibil', 'Ersel Sibil', 'actor', NULL, 'https://boxofficeturkiye.com/dizi/ozelden-yuruyenler--1616'),
  ('ozelden-yuruyenler', 'publisher-ozgur-uysal', 'Özgür Uysal', 'writer', NULL, 'https://www.chip.com.tr/amp/haber/gain-komedi-dizisi-ozelden-yuruyenler-basladi-iste-konusu-oyunculari_92676.html'),
  ('ozelden-yuruyenler', 'publisher-burak-altindag', 'Burak Altındağ', 'writer', NULL, 'https://www.chip.com.tr/amp/haber/gain-komedi-dizisi-ozelden-yuruyenler-basladi-iste-konusu-oyunculari_92676.html'),
  ('ozelden-yuruyenler', 'publisher-nursena-yilmaz', 'Nursena Yılmaz', 'writer', NULL, 'https://www.chip.com.tr/amp/haber/gain-komedi-dizisi-ozelden-yuruyenler-basladi-iste-konusu-oyunculari_92676.html'),
  ('ozelden-yuruyenler', 'publisher-kemalcan-ekin', 'Kemalcan Ekin', 'writer', NULL, 'https://www.chip.com.tr/amp/haber/gain-komedi-dizisi-ozelden-yuruyenler-basladi-iste-konusu-oyunculari_92676.html'),
  ('ozelden-yuruyenler', 'publisher-yigit-kalkavan', 'Yiğit Kalkavan', 'writer', NULL, 'https://www.chip.com.tr/amp/haber/gain-komedi-dizisi-ozelden-yuruyenler-basladi-iste-konusu-oyunculari_92676.html')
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
