-- Hayat Yokuşu ran for 20 daily episodes before continuing as Yedikule Hayat Yokuşu.
-- Season finale: https://www.youtube.com/watch?v=mcocjy9pAQs
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yedikule-hayat-yokusu', 'Yedikule Hayat Yokuşu', 2014, 'Drama', 'drama', 'https://www.mesutucakan.com/filmografi/yedikule.html', 'https://www.diziler.com/dizi/hayat-yokusu', ARRAY[20,6], 'TRT 1');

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
       (number + COALESCE((SELECT SUM(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('yedikule-hayat-yokusu', 'tvmaze-192520', 'Cem Davran', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'tvmaze-137260', 'Asuman Dabak', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'publisher-elvan-boran', 'Elvan Boran', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'tvmaze-138383', 'Rojda Demirer', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'publisher-samil-kafkas', 'Şamil Kafkas', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'tvmaze-182063', 'Levent Özdilek', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'publisher-selahattin-tasdogen', 'Selahattin Taşdöğen', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'publisher-gizem-guven', 'Gizem Güven', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'tvmaze-138062', 'Esin Gündoğdu', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'tvmaze-193603', 'Defne Yalnız', 'actor', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'publisher-mesut-ucakan', 'Mesut Uçakan', 'director', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'publisher-ozer-kiziltan', 'Özer Kızıltan', 'director', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'wikidata-q106416325', 'Şafak Bal', 'director', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html'),
  ('yedikule-hayat-yokusu', 'publisher-kalemisi-ekibi', 'Kalemişi Ekibi', 'writer', NULL, 'https://www.mesutucakan.com/filmografi/yedikule.html')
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
