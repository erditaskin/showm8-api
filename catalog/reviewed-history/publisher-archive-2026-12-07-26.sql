-- Turkish series verified against TRT archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('muhurlu-guller', 'Mühürlü Güller', 2003, 'Drama', 'drama', 'https://www.sinemalar.com/film/12177/muhurlu-guller', 'https://cdn-i.pr.trt.com.tr/trtsales/g/trt-sales-drama-2025.pdf#page=56', ARRAY[41], 'TRT 1'),
  ('havada-bulut', 'Havada Bulut', 2003, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16', 'https://www.youtube.com/watch?v=iy2oz_d0uqM', ARRAY[4], 'TRT 1'),
  ('firtina-hayatlar', 'Fırtına Hayatlar', 2004, 'Drama', 'drama', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116', 'https://www.trtavaz.com.tr/program/firtina-hayatlar/10444', ARRAY[13], 'TRT 1');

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
  ('muhurlu-guller', 'tvmaze-130946', 'Aydan Şener', 'actor', 'Mualla', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'tvmaze-137275', 'İlhan Şeşen', 'actor', 'Cemal', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'tvmaze-458557', 'Sevtap Çapan', 'actor', 'Mehtap / Münire', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'tvmaze-139417', 'Funda İlhan', 'actor', 'Canan', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-ahmet-uz', 'Ahmet Uz', 'actor', 'Adnan', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'tvmaze-138251', 'Erkan Sever', 'actor', 'Tevfik', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-tarik-serbetcioglu', 'Tarık Şerbetçioğlu', 'actor', 'Ayhan', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'tvmaze-137267', 'Serdar Orçin', 'actor', 'Esat', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-almila-uluer', 'Almila Uluer', 'actor', 'Olcay', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-parla-senol', 'Parla Şenol', 'actor', 'Firdevs', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'tvmaze-136606', 'Engin Altan Düzyatan', 'actor', 'Engin', 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-hakan-gurtop', 'Hakan Gürtop', 'director', NULL, 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-cemal-karman', 'Cemal Karman', 'director', NULL, 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-cetin-buyukakin', 'Çetin Büyükakın', 'writer', NULL, 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-filiz-terzi', 'Filiz Terzi', 'writer', NULL, 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'publisher-omer-pinar', 'Ömer Pınar', 'writer', NULL, 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('muhurlu-guller', 'pilot-ertan-kurtulan', 'Ertan Kurtulan', 'writer', NULL, 'https://www.sinemalar.com/film/12177/muhurlu-guller'),
  ('havada-bulut', 'publisher-nihat-ileri', 'Nihat İleri', 'actor', 'Köpekli Adam', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'tvmaze-378816', 'Nilüfer Açıkalın', 'actor', 'Seher', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'tvmaze-98160', 'Levent Ülgen', 'actor', 'Bayram', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'tvmaze-137664', 'Ahmet Saraçoğlu', 'actor', 'Zülfikar', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'tvmaze-137627', 'Özgü Namal', 'actor', 'Yorgia', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'tvmaze-121978', 'Songül Öden', 'actor', 'Ayşe', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'tvmaze-189250', 'Nur Sürer', 'actor', 'Marika', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'publisher-ayla-algan', 'Ayla Algan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'tvmaze-136951', 'Ozan Güven', 'actor', 'Necip', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'tvmaze-206068', 'Erdal Tosun', 'actor', 'Yunus', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'publisher-tarik-alpagut', 'Tarık Alpagut', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('havada-bulut', 'publisher-ayfer-tunc', 'Ayfer Tunç', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2003/2/19/16'),
  ('firtina-hayatlar', 'publisher-karahan-sagioglu', 'Karahan Sağıoğlu', 'actor', 'Bora', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'publisher-zeynep-hurol', 'Zeynep Hürol', 'actor', 'Gülnaz', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'publisher-levent-inanir', 'Levent İnanır', 'actor', 'Poyraz', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'tvmaze-190714', 'Perihan Savaş', 'actor', 'Meryem', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', 'Hilmi', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'tvmaze-197106', 'Selçuk Özer', 'actor', 'Refik', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'publisher-yosi-mizrahi', 'Yosi Mizrahi', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'tvmaze-218828', 'Suavi Eren', 'actor', 'Recep', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'tvmaze-190323', 'Hüseyin Soysalan', 'actor', 'Mümtaz', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'publisher-tugba-altintop', 'Tuğba Altıntop', 'actor', 'Ayşe', 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'publisher-hilmi-akyalcin', 'Hilmi Akyalçın', 'director', NULL, 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116'),
  ('firtina-hayatlar', 'publisher-aydin-yesilyurt', 'Aydın Yeşilyurt', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/firtina-hayatlar-1116')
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
