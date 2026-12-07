-- The eight-episode atv run is corroborated by contemporary viewing reports.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('fesupanallah', 'Fesupanallah', 2007, 'Komedi', 'comedy', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683', 'https://22dakika.org/reyting-canavarinin-yuttugu-diziler/', ARRAY[8], 'atv');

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
  ('fesupanallah', 'tvmaze-192520', 'Cem Davran', 'actor', 'Gülüm Arif', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-190885', 'Kadir Çöpdemir', 'actor', 'Tırtıl Necmi', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-190884', 'Hasan Kaçan', 'actor', 'Pamuk Hüseyin', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-137379', 'Hatice Şendil', 'actor', 'Gülpare', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-ozlem-tekin', 'Özlem Tekin', 'actor', 'Jaguar Yasemin', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-safak-sezer', 'Şafak Sezer', 'actor', 'Cesur', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-sebnem-ozinal', 'Şebnem Özinal', 'actor', 'Sema Karaduman', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-206068', 'Erdal Tosun', 'actor', NULL, 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-137266', 'Ayşen Gruda', 'actor', NULL, 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-ahmet-yenilmez', 'Ahmet Yenilmez', 'actor', 'Kahraman', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-185834', 'Necmi Yapıcı', 'actor', 'Yıldız Bademyalı', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-didem-guruzumcu', 'Didem Gürüzümcü', 'actor', 'Nalan', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-aslihan-erguvan', 'Aslıhan Erguvan', 'actor', 'Sevgi', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-193592', 'Kerim Yağcı', 'actor', 'Suat', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-ozkan-metin', 'Özkan Metin', 'actor', 'Açıkalın', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-levent-cicek', 'Levent Çiçek', 'actor', NULL, 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-muhammed-ali-tuncer', 'Muhammed Ali Tuncer', 'actor', 'Köşebent Hayati', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'publisher-begum-tosun', 'Begüm Tosun', 'actor', NULL, 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-137285', 'Demir Karahan', 'actor', 'Müdür Demir', 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'pilot-zubeyr-sasmaz', 'Zübeyr Şaşmaz', 'director', NULL, 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683'),
  ('fesupanallah', 'tvmaze-190884', 'Hasan Kaçan', 'writer', NULL, 'https://www.diziler.com/haber/fesuphanallah-cok-farkli-geliyor-683')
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
