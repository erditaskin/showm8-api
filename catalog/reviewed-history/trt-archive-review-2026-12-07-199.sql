-- Original episode counts for two Turkish-language serials broadcast by TRT in 1979.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ramazan-sokagi-1979', 'Ramazan Sokağı', 1979, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29', 'https://www.dizidoktoru.com/saglik-olsun-siz-bozulmayin', ARRAY[4], 'TRT 1'),
  ('trafik-cezasi-1979', 'Trafik Cezası', 1979, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/milliyet2/1979-10-27/10', 'https://www.gastearsivi.com/gazete/milliyet2/1979-10-27/10', ARRAY[2], 'TRT 1');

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
  ('ramazan-sokagi-1979', 'publisher-orcun-sonat', 'Orçun Sonat', 'actor', 'Davulcu', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-suna-pekuysal', 'Suna Pekuysal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-aysegul-atik', 'Ayşegül Atik', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-ata-tilmac', 'Ata Tilmaç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-mehtap-ar', 'Mehtap Ar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-nejat-ileri', 'Nejat İleri', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-ayse-cakar', 'Ayşe Çakar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-leman-akcatepe', 'Leman Akçatepe', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-niyazi-er', 'Niyazi Er', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-08-06/29'),
  ('ramazan-sokagi-1979', 'publisher-aydogan-ergezen', 'Aydoğan Ergezen', 'director', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1979-09-18/10'),
  ('trafik-cezasi-1979', 'tvmaze-137501', 'Can Gürzap', 'actor', 'Giovanni Pinedus', 'https://www.gastearsivi.com/gazete/milliyet2/1979-10-27/10'),
  ('trafik-cezasi-1979', 'publisher-resit-gurzap', 'Reşit Gürzap', 'actor', 'Savcı', 'https://www.gastearsivi.com/gazete/milliyet2/1979-06-12/8'),
  ('trafik-cezasi-1979', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1979-06-12/8'),
  ('trafik-cezasi-1979', 'publisher-paola-levi', 'Paola Levi', 'writer', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1979-10-27/10')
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
