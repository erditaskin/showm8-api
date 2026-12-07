-- TRT original broadcast cuts verified in tabii. Bir Yastıkta follows Ahsen and Kartal.
-- Bir Yusuf Masalı supplemental writing credits: https://www.sinematurk.com/film/51275-bir-yusuf-masali/
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bir-yusuf-masali', 'Bir Yusuf Masalı', 2014, 'Drama', 'drama', 'https://www.youtube.com/watch?v=UGXaQW0fYV8', 'https://www.tabii.com/tr/detail/189265/bir-yusuf-masali', ARRAY[21], 'TRT 1'),
  ('bir-yastikta', 'Bir Yastıkta', 2013, 'Komedi', 'comedy', 'https://televizyongazetesi.com/dizi/bir-yastikta/', 'https://www.tabii.com/tr/detail/188987/bir-yastikta', ARRAY[14], 'TRT 1');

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
  ('bir-yusuf-masali', 'tvmaze-195764', 'İnan Ulaş Torun', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-nur-erkul', 'Nur Erkul', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'tvmaze-113569', 'Tarık Ünlüoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'tvmaze-193590', 'Emin Gürsoy', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-mehmet-usta', 'Mehmet Usta', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'tvmaze-137281', 'İsmail Hakkı', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-rozet-hubes', 'Rozet Hubeş', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'tvmaze-321464', 'Burak Satıbol', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-omur-arpaci', 'Ömür Arpacı', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-aycin-tuyun', 'Ayçin Tuyun', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'tvmaze-189192', 'Berkay Akın', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-seyma-burcu-gul', 'Şeyma Burcu Gül', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'tvmaze-137885', 'Ezgi Tombul', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'tvmaze-190935', 'Benian Dönmez', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-tuba-erdem', 'Tuba Erdem', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'tvmaze-370565', 'Elif Nur Kerkük', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-caner-kadayifci', 'Caner Kadayıfçı', 'actor', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-hakan-arslan', 'Hakan Arslan', 'director', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-hakan-haksun', 'Hakan Haksun', 'writer', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-serap-ozgur', 'Serap Özgür', 'writer', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yusuf-masali', 'publisher-eda-karakoc', 'Eda Karakoç', 'writer', NULL, 'https://www.youtube.com/watch?v=UGXaQW0fYV8'),
  ('bir-yastikta', 'tvmaze-137897', 'Özge Borak', 'actor', 'Ahsen', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'tvmaze-303351', 'Bülent Emrah Parlak', 'actor', 'Kartal', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'tvmaze-206068', 'Erdal Tosun', 'actor', 'Hüseyin Şevki', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'tvmaze-137543', 'Seray Gözler', 'actor', 'Halide', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'tvmaze-138231', 'Suzan Aksoy', 'actor', 'Dilruba', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'tvmaze-190299', 'Sinan Çalışkanoğlu', 'actor', 'Şafak', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'tvmaze-209299', 'Boncuk Yılmaz', 'actor', 'Şifa', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'publisher-tolga-canbeyli', 'Tolga Canbeyli', 'actor', 'Vatan', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'publisher-firat-can-aydin', 'Fırat Can Aydın', 'actor', 'Metin', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'publisher-yagmur-yilmaz', 'Yağmur Yılmaz', 'actor', 'Sümbül', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'publisher-efe-kayra-yildirim', 'Efe Kayra Yıldırım', 'actor', 'Azim', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'tvmaze-209871', 'Cihan Şimşek', 'actor', 'Poyraz', 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'publisher-omer-ugur', 'Ömer Uğur', 'director', NULL, 'https://televizyongazetesi.com/dizi/bir-yastikta/'),
  ('bir-yastikta', 'publisher-cuneyt-inay', 'Cüneyt İnay', 'writer', NULL, 'https://televizyongazetesi.com/dizi/bir-yastikta/')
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
