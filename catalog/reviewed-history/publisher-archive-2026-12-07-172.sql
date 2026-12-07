-- Star 1 premiere coverage specifies ten episodes. Later coverage counts broadcast weeks.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('karisik-is-1991', 'Karışık İş', 1991, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8', ARRAY[10], 'Star TV');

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
  ('karisik-is-1991', 'pilot-gazanfer-ozcan', 'Gazanfer Özcan', 'actor', 'Şadi', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'pilot-gonul-ulku', 'Gönül Ülkü', 'actor', 'Şehnaz', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'tvmaze-405340', 'Fulya Özcan', 'actor', 'Necla', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'tvmaze-137516', 'Gazanfer Ündüz', 'actor', 'Veli', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'publisher-saltuk-kaplangi', 'Saltuk Kaplangı', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'tvmaze-310374', 'İsmail İncekara', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'publisher-fusun-onal', 'Füsun Önal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'publisher-goksel-kortay', 'Göksel Kortay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'publisher-ugur-erkir', 'Uğur Erkır', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'publisher-atay-sozer', 'Atay Sözer', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8'),
  ('karisik-is-1991', 'tvmaze-405340', 'Fulya Özcan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/20/8')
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
