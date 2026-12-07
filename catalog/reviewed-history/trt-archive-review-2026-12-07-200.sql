-- A cast member recorded the 11-episode run of Sizin Dershane.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sizin-dershane', 'Sizin Dershane', 1979, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/milliyet2/1979-12-23/10', 'https://dergipark.org.tr/tr/pub/eeder/issue/82272/1399956#page=13', ARRAY[11], 'TRT 1');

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
  ('sizin-dershane', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'actor', 'Adnan Pazarlama', 'https://www.gastearsivi.com/gazete/tvde7gun/1980-03-17/25'),
  ('sizin-dershane', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'writer', NULL, 'https://www.ortaoyuncular.com/ferhan-sensoy'),
  ('sizin-dershane', 'publisher-tuncay-ozinel', 'Tuncay Özinel', 'actor', NULL, 'https://www.salom.com.tr/haber/119617/turk-tiyatrosunun-muhafiziydi-ferhan-sensoy'),
  ('sizin-dershane', 'publisher-ilhan-daner', 'İlhan Daner', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1979-12-23/10'),
  ('sizin-dershane', 'publisher-necdet-mahfi-ayral', 'Necdet Mahfi Ayral', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1979-12-23/10'),
  ('sizin-dershane', 'publisher-semra-ozgur', 'Semra Özgür', 'actor', 'Zuhal', 'https://www.gastearsivi.com/gazete/tvde7gun/1980-02-11/4'),
  ('sizin-dershane', 'publisher-selda-tosun', 'Selda Tosun', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1979-12-23/10'),
  ('sizin-dershane', 'publisher-zeynep-tedu', 'Zeynep Tedü', 'actor', 'Mücella', 'https://www.gastearsivi.com/gazete/milliyet2/1980-01-27/8'),
  ('sizin-dershane', 'publisher-nuran-aksoy', 'Nuran Aksoy', 'actor', 'Suna', 'https://www.gastearsivi.com/gazete/milliyet2/1980-01-27/8'),
  ('sizin-dershane', 'publisher-mine-sun', 'Mine Sun', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-05-12/9')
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

WITH additions(id, name, kind, source) AS (
VALUES
  ('publisher-suna-pekuysal', 'Suna Pekuysal', 'actor', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-03-17/6'),
  ('publisher-perran-kutman', 'Perran Kutman', 'actor', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-03-17/6')
), missing AS (
  SELECT jsonb_agg(to_jsonb(additions)) AS entries
  FROM additions, app_reference r
  WHERE r.name = 'credits'
    AND NOT EXISTS (
      SELECT 1 FROM jsonb_array_elements(r.value->'giyim-kusam-dunyasi') e
      WHERE e->>'id' = additions.id AND e->>'kind' = additions.kind
    )
)
UPDATE app_reference r
SET value = jsonb_set(r.value, '{giyim-kusam-dunyasi}', (r.value->'giyim-kusam-dunyasi') || missing.entries, false)
FROM missing
WHERE r.name = 'credits' AND missing.entries IS NOT NULL;

COMMIT;
