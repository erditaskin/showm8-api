-- TRT archive review. Contemporary broadcast listing: https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/9/5/16
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('guvercin-vadisi', 'Güvercin Vadisi', 2002, 'Dizi', NULL, 'https://www.sinematurk.com/film/17597-guevercin-vadisi', 'https://ereglihaberleri.com/amp/haber/6971842/seyyid-demir-hayatini-kaybetti', ARRAY[13], 'TRT 1');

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
  ('guvercin-vadisi', 'publisher-ekrem-erdinc', 'Ekrem Erdinç', 'actor', 'Salih', 'https://www.sinematurk.com/film/17597-guevercin-vadisi'),
  ('guvercin-vadisi', 'publisher-cetin-yeltekin', 'Çetin Yeltekin', 'actor', 'Kemal', 'https://www.sinematurk.com/film/17597-guevercin-vadisi'),
  ('guvercin-vadisi', 'publisher-umit-acar', 'Ümit Acar', 'actor', NULL, 'https://www.sinematurk.com/film/17597-guevercin-vadisi'),
  ('guvercin-vadisi', 'publisher-ercan-demirel', 'Ercan Demirel', 'actor', NULL, 'https://www.sinematurk.com/film/17597-guevercin-vadisi'),
  ('guvercin-vadisi', 'publisher-fatma-guzen', 'Fatma Güzen', 'actor', 'Gülsefa', 'https://www.sinematurk.com/film/17597-guevercin-vadisi'),
  ('guvercin-vadisi', 'publisher-seyyid-demir', 'Seyyid Demir', 'actor', 'Orman muhafaza memuru', 'https://www.sinematurk.com/film/17597-guevercin-vadisi'),
  ('guvercin-vadisi', 'publisher-hilmi-akyalcin', 'Hilmi Akyalçın', 'director', NULL, 'https://www.sinematurk.com/film/17597-guevercin-vadisi'),
  ('guvercin-vadisi', 'publisher-zeynep-alanc', 'Zeynep Alanç', 'writer', NULL, 'https://www.sinematurk.com/film/17597-guevercin-vadisi')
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
