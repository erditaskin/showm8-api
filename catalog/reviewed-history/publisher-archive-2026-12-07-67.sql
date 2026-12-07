-- Kanal 6 archive review. Contemporary broadcast schedule: https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/6/10
-- Supplementary cast and Ayşen Tekin spelling: https://sineevren.com/film/8055-yedikuleli-mihriban
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yedikuleli-mihriban', 'Yedikuleli Mihriban', 1992, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18', 'https://acikerisim.msgsu.edu.tr/xmlui/bitstream/handle/20.500.14124/3598/204434.pdf?isAllowed=y&sequence=1#page=70', ARRAY[10], 'Kanal 6');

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
  ('yedikuleli-mihriban', 'tvmaze-136949', 'Nebahat Çehre', 'actor', 'Mihriban', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-atacan-arseven', 'Atacan Arseven', 'actor', 'Suat', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-muammer-esi', 'Muammer Esi', 'actor', 'Nurettin', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-aylin-zobaroglu', 'Aylin Zobaroğlu', 'actor', 'Nilgün', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-sevinc-pekin', 'Sevinç Pekin', 'actor', 'Sevim', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-gul-yalaz', 'Gül Yalaz', 'actor', 'Nejla', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-ibrahim-hindistan', 'İbrahim Hindistan', 'actor', 'Osman', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-nur-incegul', 'Nur İncegül', 'actor', 'İclal', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-yuksel-tekin', 'Yüksel Tekin', 'actor', 'Beytullah', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-ihsan-gedik', 'İhsan Gedik', 'actor', 'Muammer', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'tvmaze-138241', 'Serdar Gökhan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-can-basak', 'Can Başak', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-aysen-tekin', 'Ayşen Tekin', 'actor', 'Aysel', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-selim-ileri', 'Selim İleri', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18'),
  ('yedikuleli-mihriban', 'publisher-selim-ileri', 'Selim İleri', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/18')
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
