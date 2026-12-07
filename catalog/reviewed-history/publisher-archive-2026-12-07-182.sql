-- Separate from the 2006 Star TV production with the same title.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('taslarin-sirri-1992', 'Taşların Sırrı', 1992, 'Drama', 'drama', 'https://huseyin-simsek.com/tarik-akan-daha-yapilacak-o-kadar-cok-sey-var-ki/', 'https://cdnc.heyzine.com/files/uploaded/v2/9770ea572ed422967e3efda59a7e2a78928e4365.pdf#page=26', ARRAY[13], 'Star TV');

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
  ('taslarin-sirri-1992', 'publisher-tarik-akan', 'Tarık Akan', 'actor', 'Kuray', 'https://huseyin-simsek.com/tarik-akan-daha-yapilacak-o-kadar-cok-sey-var-ki/'),
  ('taslarin-sirri-1992', 'publisher-aysegul-aldinc', 'Ayşegül Aldinç', 'actor', 'Tomris', 'https://huseyin-simsek.com/tarik-akan-daha-yapilacak-o-kadar-cok-sey-var-ki/'),
  ('taslarin-sirri-1992', 'publisher-merih-akalin', 'Merih Akalın', 'actor', NULL, 'https://sinematurkiye.com/dizi/taslarin-sirri'),
  ('taslarin-sirri-1992', 'publisher-tuncer-necmioglu', 'Tuncer Necmioğlu', 'actor', NULL, 'https://sinematurkiye.com/dizi/taslarin-sirri'),
  ('taslarin-sirri-1992', 'publisher-bilge-zobu', 'Bilge Zobu', 'actor', NULL, 'https://sinematurkiye.com/dizi/taslarin-sirri'),
  ('taslarin-sirri-1992', 'publisher-coskun-gogen', 'Coşkun Göğen', 'actor', NULL, 'https://sinematurkiye.com/dizi/taslarin-sirri'),
  ('taslarin-sirri-1992', 'tvmaze-166067', 'Menderes Samancılar', 'actor', NULL, 'https://sinematurkiye.com/dizi/taslarin-sirri'),
  ('taslarin-sirri-1992', 'publisher-yusuf-kurcenli', 'Yusuf Kurçenli', 'director', NULL, 'https://huseyin-simsek.com/tarik-akan-daha-yapilacak-o-kadar-cok-sey-var-ki/'),
  ('taslarin-sirri-1992', 'publisher-burcay-anger', 'H. Burçay Anger', 'writer', NULL, 'https://huseyin-simsek.com/tarik-akan-daha-yapilacak-o-kadar-cok-sey-var-ki/')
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
