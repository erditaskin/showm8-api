\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('seddulbahir-32-saat', 'Seddülbahir 32 Saat', 2016, 'Tarih', 'history', 'https://www.tvmaze.com/shows/81298/seddulbahir-32-saat', 'https://www.tabii.com/tr/detail/1661/seddulbahir-32-saat', ARRAY[4]),
  ('kurtulus-1994', 'Kurtuluş', 1994, 'Tarih', 'history', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23', 'https://sinematurkiye.com/dizi/kurtulus', ARRAY[6]),
  ('hanimin-ciftligi-1990', 'Hanımın Çiftliği', 1990, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-02-25/26', 'https://www.tabii.com/tr/detail/7292/hanimin-ciftligi', ARRAY[8]),
  ('kurulus-osmancik', 'Kuruluş: Osmancık', 1988, 'Tarih', 'history', 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/1/10/4', 'https://www.tabii.com/tr/detail/151412', ARRAY[12]),
  ('yaprak-dokumu-1988', 'Yaprak Dökümü', 1988, 'Drama', 'drama', 'https://www.youtube.com/watch?v=ESXlW1-Xzb0', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23', ARRAY[7]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed TRT identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'status', 'ended',
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

UPDATE shows SET poster='https://s8-media.erdapi.com/catalog/shows/81298/posters/640/54743526ca60e9e2.webp',
  metadata=metadata || jsonb_build_object('providerId','81298','sourceLicense','CC BY-SA',
    'posterSmall','https://s8-media.erdapi.com/catalog/shows/81298/posters/320/086ba577c762f28b.webp','posterSourceUrl','https://static.tvmaze.com/uploads/images/original_untouched/546/1366572.jpg')
WHERE slug='seddulbahir-32-saat'
  AND poster='https://s8-media.erdapi.com/catalog/placeholders/show.webp';

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('seddulbahir-32-saat', 'tvmaze-136224', 'İbrahim Çelikkol', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'tvmaze-182192', 'Murat Ünalmış', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'tvmaze-129263', 'Dolunay Soysert', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'tvmaze-137652', 'İlker Aksum', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'tvmaze-170613', 'Uğur Güneş', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'tvmaze-182199', 'Hakan Kurtaş', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'tvmaze-137494', 'Deniz Celiloğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'publisher-gulsim-ali', 'Gülsim Ali', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'tvmaze-136947', 'Okan Yalabık', 'actor', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'publisher-yasin-uslu', 'Yasin Uslu', 'director', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('seddulbahir-32-saat', 'publisher-funda-cetin', 'Funda Çetin', 'writer', NULL, 'https://www.youtube.com/watch?v=XvKb-6ToXCU'),
  ('kurtulus-1994', 'publisher-rutkay-aziz', 'Rutkay Aziz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23'),
  ('kurtulus-1994', 'publisher-savas-dincel', 'Savaş Dinçel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23'),
  ('kurtulus-1994', 'tvmaze-152405', 'Ayda Aksel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23'),
  ('kurtulus-1994', 'publisher-mahmut-cevher', 'Mahmut Cevher', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23'),
  ('kurtulus-1994', 'publisher-asli-oyken', 'Aslı Öyken', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23'),
  ('kurtulus-1994', 'tvmaze-138431', 'Ege Aydan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23'),
  ('kurtulus-1994', 'publisher-ziya-oztan', 'Ziya Öztan', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23'),
  ('kurtulus-1994', 'publisher-turgut-ozakman', 'Turgut Özakman', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1994/3/22/23'),
  ('hanimin-ciftligi-1990', 'tvmaze-122588', 'Fikret Hakan', 'actor', 'Muzaffer Bey', 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('hanimin-ciftligi-1990', 'publisher-ilknur-bozkurt', 'İlknur Bozkurt', 'actor', NULL, 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('hanimin-ciftligi-1990', 'publisher-bulut-aras', 'Bulut Aras', 'actor', NULL, 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('hanimin-ciftligi-1990', 'publisher-umit-yesin', 'Ümit Yesin', 'actor', NULL, 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('hanimin-ciftligi-1990', 'publisher-erol-tas', 'Erol Taş', 'actor', NULL, 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('hanimin-ciftligi-1990', 'tvmaze-138176', 'Gülben Ergen', 'actor', 'Fatma', 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('hanimin-ciftligi-1990', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('hanimin-ciftligi-1990', 'publisher-unal-kupeli', 'Ünal Küpeli', 'writer', NULL, 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('hanimin-ciftligi-1990', 'publisher-hasmet-zeybek', 'Haşmet Zeybek', 'writer', NULL, 'https://www.sinematurk.com/film/7458-hanimin-ciftligi/'),
  ('kurulus-osmancik', 'tvmaze-205630', 'Cihan Ünal', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'publisher-yasar-alptekin', 'Yaşar Alptekin', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'publisher-sema-yunak', 'Sema Yunak', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'publisher-haluk-kurtoglu', 'Haluk Kurtoğlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'publisher-erol-tas', 'Erol Taş', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'publisher-kazim-kartal', 'Kazım Kartal', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'tvmaze-310371', 'Baykal Saran', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'tvmaze-98164', 'Ferdi Merter', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'publisher-kenan-pars', 'Kenan Pars', 'actor', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'director', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('kurulus-osmancik', 'publisher-tarik-bugra', 'Tarık Buğra', 'writer', NULL, 'https://www.tabii.com/tr/detail/151412'),
  ('yaprak-dokumu-1988', 'publisher-kerim-afsar', 'Kerim Afşar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23'),
  ('yaprak-dokumu-1988', 'publisher-tarik-tarcan', 'Tarık Tarcan', 'actor', 'Şevket', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23'),
  ('yaprak-dokumu-1988', 'publisher-semra-savas', 'Semra Savaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23'),
  ('yaprak-dokumu-1988', 'tvmaze-152405', 'Ayda Aksel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23'),
  ('yaprak-dokumu-1988', 'publisher-serap-aksoy', 'Serap Aksoy', 'actor', 'Fikret', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23'),
  ('yaprak-dokumu-1988', 'publisher-sevtap-parman', 'Sevtap Parman', 'actor', 'Ferhunde', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23'),
  ('yaprak-dokumu-1988', 'publisher-yasemin-alkaya', 'Yasemin Alkaya', 'actor', 'Necla', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23'),
  ('yaprak-dokumu-1988', 'publisher-ayhan-onal', 'Ayhan Önal', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23'),
  ('yaprak-dokumu-1988', 'publisher-bulent-oran', 'Bülent Oran', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-03-07/23')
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
