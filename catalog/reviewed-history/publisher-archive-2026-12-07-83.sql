-- Erler Film confirms Show TV and the finale. Season boundary: https://sinemaz.com/dizi/zehirli-cicek
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('zehirli-cicek', 'Zehirli Çiçek', 2000, 'Drama', 'drama', 'https://www.sinematurk.com/film/7695-zehirli-cicek', 'https://www.youtube.com/watch?v=LvnCzmAlf8A', ARRAY[14,7], 'Show TV');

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
       (number + COALESCE((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('zehirli-cicek', 'tvmaze-195762', 'Çağla Şıkel', 'actor', 'Nazan Göktan', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-aysun-kayaci', 'Aysun Kayacı', 'actor', 'Ayşin', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-tugba-ozay', 'Tuğba Özay', 'actor', 'Nilgün', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-tarik-tarcan', 'Tarık Tarcan', 'actor', 'Bekir Göktan', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'tvmaze-182063', 'Levent Özdilek', 'actor', 'Bekir Göktan', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'tvmaze-181223', 'Kerem Alışık', 'actor', 'Orhan', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-ozlem-savas', 'Özlem Savaş', 'actor', 'Nevin', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'tvmaze-122587', 'Burak Hakkı', 'actor', 'Ekrem', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-faruk-peker', 'Faruk Peker', 'actor', 'Cevat', 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-zuhal-topal', 'Zuhal Topal', 'actor', NULL, 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-petek-dincoz', 'Petek Dinçöz', 'actor', NULL, 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-timur-guven', 'Timur Güven', 'actor', NULL, 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-samim-deger', 'Samim Değer', 'director', NULL, 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-temel-gursu', 'Temel Gürsu', 'director', NULL, 'https://www.sinematurk.com/film/7695-zehirli-cicek'),
  ('zehirli-cicek', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://www.sinematurk.com/film/7695-zehirli-cicek')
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
