-- Five-episode TRT 1 miniseries verified against the broadcaster archive.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('dengi-dengine', 'Dengi Dengine', 2019, 'Komedi', 'comedy', 'https://www.trt1.com.tr/diziler/dengi-dengine', 'https://www.tabii.com/tr/detail/188771/dengi-dengine', ARRAY[5], 'TRT 1'),
  ('son-destan', 'Son Destan', 2017, 'Drama', 'drama', 'https://www.trt1.com.tr/diziler/son-destan', 'https://www.trt1.com.tr/diziler/son-destan/bolum', ARRAY[5], 'TRT 1');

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
  ('dengi-dengine', 'tvmaze-162686', 'Bora Akkaş', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-138243', 'Su Kutlu', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-404323', 'Baran Can Eraslan', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-206074', 'Şinasi Yurtsever', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-190935', 'Benian Dönmez', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-138447', 'Dilek Çelebi', 'actor', 'Sevcan', 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-136755', 'Bülent Seyran', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-310445', 'Uğur Serhan', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-190886', 'Ergül Miray Şahin', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-170618', 'Musab Ekici', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'publisher-cemre-polat', 'Cemre Polat', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-467939', 'Ozan Çelik', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'publisher-yigit-ege-yazar', 'Yiğit Ege Yazar', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'publisher-omer-turan', 'Ömer Turan', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'publisher-jale-aylanc', 'Jale Aylanç', 'actor', 'Mevlüde', 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'publisher-murat-kekilli', 'Murat Kekilli', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'tvmaze-137235', 'Altan Erkekli', 'actor', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'publisher-osman-nail-dogan', 'Osman Nail Doğan', 'director', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'publisher-murad-zaloglu', 'Murad Zaloğlu', 'director', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('dengi-dengine', 'publisher-osman-nail-dogan', 'Osman Nail Doğan', 'writer', NULL, 'https://www.trt1.com.tr/diziler/dengi-dengine'),
  ('son-destan', 'tvmaze-138678', 'Bülent İnal', 'actor', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'tvmaze-101023', 'Sedef Avcı', 'actor', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'tvmaze-137634', 'Selçuk Yöntem', 'actor', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'tvmaze-137271', 'Fatih Artman', 'actor', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'tvmaze-139009', 'Ekin Türkmen', 'actor', 'Selvi', 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'tvmaze-201876', 'Güneş Hayat', 'actor', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'tvmaze-187035', 'Ecem Çalık', 'actor', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'tvmaze-152926', 'Şebnem Dilligil', 'actor', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'publisher-caner-alkaya', 'Caner Alkaya', 'actor', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'wikidata-q117862269', 'Şenol Sönmez', 'director', NULL, 'https://www.trt1.com.tr/diziler/son-destan'),
  ('son-destan', 'publisher-ali-ulvi-hunkar', 'Ali Ulvi Hünkar', 'writer', NULL, 'https://www.trt1.com.tr/diziler/son-destan')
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
