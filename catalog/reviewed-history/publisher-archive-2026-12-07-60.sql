-- TRT 1 archive review. The director retrospective documents seven episodes and the 2001 schedule confirms broadcast. Writer and genre are unverified.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('merhaba-new-york', 'Merhaba New York', 2001, 'Dizi', NULL, 'https://sinematikdergi.com/2011/12/ismail-gunes-25inci-yil-kutlamasi/', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2001/11/1/14', ARRAY[7], 'TRT 1');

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
         'sourceUrl', source, 'episodeSourceUrl', episode_source)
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
  ('merhaba-new-york', 'tvmaze-137997', 'Güven Kıraç', 'actor', NULL, 'https://sinematikdergi.com/2011/12/ismail-gunes-25inci-yil-kutlamasi/'),
  ('merhaba-new-york', 'publisher-defne-halman', 'Defne Halman', 'actor', NULL, 'https://sinematikdergi.com/2011/12/ismail-gunes-25inci-yil-kutlamasi/'),
  ('merhaba-new-york', 'publisher-atilla-kursun', 'Atilla Kurşun', 'actor', NULL, 'https://sinematikdergi.com/2011/12/ismail-gunes-25inci-yil-kutlamasi/'),
  ('merhaba-new-york', 'tvmaze-300185', 'Özgür Özberk', 'actor', NULL, 'https://sinematikdergi.com/2011/12/ismail-gunes-25inci-yil-kutlamasi/'),
  ('merhaba-new-york', 'publisher-ismail-gunes', 'İsmail Güneş', 'director', NULL, 'https://sinematikdergi.com/2011/12/ismail-gunes-25inci-yil-kutlamasi/')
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
