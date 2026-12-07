-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('uc-kadin', 'Üç Kadın', 2005, 'Drama', 'drama', 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2024.pdf#page=54', 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2024.pdf#page=54', ARRAY[26], 'TRT 1'),
  ('cumbadan-rumbaya', 'Cumbadan Rumbaya', 2005, 'Drama', 'drama', 'https://www.sinematurk.com/film/8832-cumbadan-rumbaya', 'https://www.trtdinle.com/show/cumbadan-rumbaya', ARRAY[5], 'TRT 1'),
  ('donme-dolap', 'Dönme Dolap', 2005, 'Drama', 'drama', 'https://gokhankirdar.io/biyografi', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c089/tbmm22089118.pdf#page=96', ARRAY[13], 'TRT 1'),
  ('ayva-sari-nar-kirmizi', 'Ayva Sarı Nar Kırmızı', 2004, 'Drama', 'drama', 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d22/c063/tbmm22063015.pdf#page=169', ARRAY[13], 'TRT 1');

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
  ('uc-kadin', 'tvmaze-122588', 'Fikret Hakan', 'actor', NULL, 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2024.pdf#page=54'),
  ('uc-kadin', 'tvmaze-154210', 'İpek Tenolcay', 'actor', NULL, 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2024.pdf#page=54'),
  ('uc-kadin', 'publisher-nefise-karatay', 'Nefise Karatay', 'actor', NULL, 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2024.pdf#page=54'),
  ('uc-kadin', 'publisher-ceren-kalayci', 'Ceren Kalaycı', 'actor', NULL, 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2024.pdf#page=54'),
  ('uc-kadin', 'publisher-atif-yilmaz', 'Atıf Yılmaz', 'director', NULL, 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2024.pdf#page=54'),
  ('uc-kadin', 'publisher-nuran-devres', 'Nuran Devres', 'writer', NULL, 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2024.pdf#page=54'),
  ('cumbadan-rumbaya', 'publisher-arzu-yanardag', 'Arzu Yanardağ', 'actor', 'Cemile', 'https://www.sinematurk.com/film/8832-cumbadan-rumbaya'),
  ('cumbadan-rumbaya', 'publisher-halit-akcatepe', 'Halit Akçatepe', 'actor', 'Tahsin', 'https://www.sinematurk.com/film/8832-cumbadan-rumbaya'),
  ('cumbadan-rumbaya', 'tvmaze-411038', 'Selda Alkor', 'actor', NULL, 'https://www.sinematurk.com/film/8832-cumbadan-rumbaya'),
  ('cumbadan-rumbaya', 'tvmaze-204166', 'Ayhan Kavas', 'actor', 'Mühit', 'https://www.sinematurk.com/film/8832-cumbadan-rumbaya'),
  ('cumbadan-rumbaya', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'director', NULL, 'https://www.sinematurk.com/film/8832-cumbadan-rumbaya'),
  ('cumbadan-rumbaya', 'publisher-halit-refig', 'Halit Refiğ', 'writer', NULL, 'https://www.sinematurk.com/film/8832-cumbadan-rumbaya'),
  ('donme-dolap', 'publisher-salih-guney', 'Salih Güney', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-erol-kardeseci', 'Erol Kardeşeci', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-soydan-soydas', 'Soydan Soydaş', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-anta-toros', 'Anta Toros', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-hulya-savas', 'Hülya Savaş', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'tvmaze-137658', 'Bengi Öztürk', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-ozlem-cevik', 'Özlem Çevik', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-ozlem-fidan', 'Özlem Fidan', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-zeliha-guney', 'Zeliha Güney', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-ruchan-gurel', 'Rüçhan Gürel', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-cigdem-suyolcu', 'Çiğdem Suyolcu', 'actor', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'pilot-mustafa-sevki-dogan', 'Mustafa Şevki Doğan', 'director', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-zuhtu-erkan', 'Zühtü Erkan', 'writer', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-semra-dundar', 'Semra Dündar', 'writer', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-recep-sari', 'Recep Sarı', 'writer', NULL, 'https://gokhankirdar.io/biyografi'),
  ('donme-dolap', 'publisher-ayse-uner', 'Ayşe Üner', 'writer', NULL, 'https://gokhankirdar.io/biyografi'),
  ('ayva-sari-nar-kirmizi', 'publisher-aydemir-akbas', 'Aydemir Akbaş', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-muge-oruckaptan', 'Müge Oruçkaptan', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'tvmaze-209334', 'Volkan Severcan', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'tvmaze-310167', 'Tunca Aydoğan', 'actor', 'Bedir', 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-mustafa-arslan', 'Mustafa Arslan', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-nesrin-isci', 'Nesrin İşçi', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-munir-kutlug', 'Münir Kutluğ', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'tvmaze-435279', 'Selma Kutluğ', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-didem-sener', 'Didem Şener', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-alev-oraloglu', 'Alev Oraloğlu', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'tvmaze-142228', 'Turgut Tunçalp', 'actor', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-cengiz-ali-celenk', 'Cengiz Ali Çelenk', 'writer', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-mustafa-arslan', 'Mustafa Arslan', 'writer', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi'),
  ('ayva-sari-nar-kirmizi', 'publisher-vilmer-ozcinar', 'Vilmer Özçınar', 'writer', NULL, 'https://sineevren.com/film/8669-ayva-sari-nar-kirmizi')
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
