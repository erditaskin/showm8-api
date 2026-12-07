-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kopuk-dunyalar', 'Kopuk Dünyalar', 1992, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/20', ARRAY[8], 'TRT 1'),
  ('yagmur-beklerken', 'Yağmur Beklerken', 1992, 'Drama', 'drama', 'https://www.youtube.com/watch?v=tij6zRKJivM', 'https://catalogues.iksv.org/film_katalog_1993_high_res.pdf#page=200', ARRAY[6], 'TRT 1'),
  ('issizligin-ortasi', 'Issızlığın Ortası', 1991, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15', ARRAY[4], 'TRT 1'),
  ('bir-tren-yolculugu', 'Bir Tren Yolculuğu', 1988, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16', 'https://catalogues.iksv.org/film_katalog_1989_high_res.pdf#page=44', ARRAY[2], 'TRT 1');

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
  ('kopuk-dunyalar', 'tvmaze-139008', 'Mehmet Aslantuğ', 'actor', 'Kasap Hasan', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-umit-acar', 'Ümit Acar', 'actor', 'Amerikalı Necmi', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-merve-ildeniz', 'Merve İldeniz', 'actor', 'Yüksel', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-suna-yildizoglu', 'Suna Yıldızoğlu', 'actor', 'Alexandra', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-aliye-rona', 'Aliye Rona', 'actor', 'Büyükanne', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'pilot-musfik-kenter', 'Müşfik Kenter', 'actor', 'Sarhoş Nuri', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-yildirim-gencer', 'Yıldırım Gencer', 'actor', 'İzzet', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-mine-sun', 'Mine Sun', 'actor', 'Kadriye', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-selma-tarcan', 'Selma Tarcan', 'actor', 'Bohçacı', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-ali-karagoz', 'Ali Karagöz', 'actor', 'Kemal', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-kuzey-vargin', 'Kuzey Vargın', 'actor', 'Hayk Usta', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-haluk-ozenc', 'Haluk Özenç', 'actor', 'Yılmaz', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-deniz-oren', 'Deniz Ören', 'actor', 'Günay', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-gulben-inel', 'Gülben İnel', 'actor', 'Müzeyyen', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-fatih-arslan', 'Fatih Arslan', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('kopuk-dunyalar', 'publisher-tarik-dursun-kakinc', 'Tarık Dursun Kakınç', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-02-24/17'),
  ('yagmur-beklerken', 'publisher-cevdet-aricilar', 'Cevdet Arıcılar', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'tvmaze-137543', 'Seray Gözler', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'tvmaze-378816', 'Nilüfer Açıkalın', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-tuncer-necmioglu', 'Tuncer Necmioğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-sema-onur', 'Sema Önür', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-kemal-bekir', 'Kemal Bekir', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-kemal-inci', 'Kemal İnci', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-haluk-kurdoglu', 'Haluk Kurdoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-esref-kolcak', 'Eşref Kolçak', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-funda-sirinkal', 'Funda Şirinkal', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-ejder-akisik', 'Ejder Akışık', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-mehmet-keskinoglu', 'Mehmet Keskinoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'tvmaze-185340', 'Mutlu Güney', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'tvmaze-138179', 'Yeşim Alıç', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-suer-izat', 'Süer İzat', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-ferda-tancay', 'Ferda Tancay', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-zeliha-guney', 'Zeliha Güney', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-alp-giritli', 'Alp Giritli', 'actor', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-tunca-yonder', 'Tunca Yönder', 'director', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('yagmur-beklerken', 'publisher-tarik-bugra', 'Tarık Buğra', 'writer', NULL, 'https://www.youtube.com/watch?v=tij6zRKJivM'),
  ('issizligin-ortasi', 'tvmaze-158231', 'Fikret Kuşkan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('issizligin-ortasi', 'publisher-sevtap-parman', 'Sevtap Parman', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('issizligin-ortasi', 'tvmaze-199189', 'Zuhal Gencer', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('issizligin-ortasi', 'publisher-zeynep-karasu', 'Zeynep Karasu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('issizligin-ortasi', 'publisher-atacan-arseven', 'Atacan Arseven', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('issizligin-ortasi', 'publisher-haluk-kurdoglu', 'Haluk Kurdoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('issizligin-ortasi', 'publisher-asli-ongoren', 'Aslı Öngören', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('issizligin-ortasi', 'publisher-okan-uysaler', 'Okan Uysaler', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('issizligin-ortasi', 'publisher-mehmet-eroglu', 'Mehmet Eroğlu', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-11-03/15'),
  ('bir-tren-yolculugu', 'tvmaze-137543', 'Seray Gözler', 'actor', 'Zeynep', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-kemal-bekir', 'Kemal Bekir', 'actor', 'Ahmet Hamdi Tanpınar', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-mucap-ofluoglu', 'Mücap Ofluoğlu', 'actor', 'Mehmet Muhittin', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-gulsen-tuncer', 'Gülsen Tuncer', 'actor', 'Nadide', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-hulya-karakas', 'Hülya Karakaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-ruya-gunes', 'Rüya Güneş', 'actor', 'Suna', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-mehmet-atak', 'Mehmet Atak', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'tvmaze-136089', 'Zafer Ergin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-selen-senbay', 'Selen Şenbay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-ertugrul-ilgin', 'Ertuğrul İlgin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-tunca-yonder', 'Tunca Yönder', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16'),
  ('bir-tren-yolculugu', 'publisher-bahar-aydan-duru', 'Bahar Aydan Duru', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/16')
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
