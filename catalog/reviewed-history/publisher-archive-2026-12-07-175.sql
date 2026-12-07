-- Azap first run and the two 1992 Show TV production blocks of Varsayalım İsmail.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('azap-1991', 'Azap', 1991, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16', ARRAY[10], 'TRT 1');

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
  ('azap-1991', 'publisher-ali-davutoglu', 'Ali Davutoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('azap-1991', 'publisher-umit-sergen', 'Ümit Sergen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('azap-1991', 'publisher-erol-demiroz', 'Erol Demiröz', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('azap-1991', 'publisher-nurhan-ozenen', 'Nurhan Özenen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('azap-1991', 'publisher-semih-sergen', 'Semih Sergen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('azap-1991', 'tvmaze-98164', 'Ferdi Merter', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('azap-1991', 'publisher-nesrin-ugurlu', 'Nesrin Uğurlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('azap-1991', 'publisher-isa-okutan', 'İsa Okutan', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('azap-1991', 'publisher-mesut-berk', 'Mesut Berk', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16')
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

-- The first Show TV block: https://www.gastearsivi.com/gazete/tvde7gun/1992-02-16/12
-- The second thirteen-part block: https://www.gastearsivi.com/gazete/tvde7gun/1992-09-12/5
-- Autumn broadcast listing: https://egazete.cumhuriyet.com.tr/katalog/192/1992/9/26/10
INSERT INTO seasons (show_slug, number)
SELECT slug, number
FROM shows CROSS JOIN (VALUES (2), (3)) AS block(number)
WHERE slug = 'varsayalim-ismail' AND year = 1986
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT show_slug, season.number, episode.number,
       ((season.number - 2) * 13 + episode.number) || '. Bölüm'
FROM seasons AS season CROSS JOIN generate_series(1, 13) AS episode(number)
WHERE show_slug = 'varsayalim-ismail' AND season.number IN (2, 3)
ON CONFLICT DO NOTHING;

COMMIT;
