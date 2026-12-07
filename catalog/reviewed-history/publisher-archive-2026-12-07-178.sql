-- The 1992 Teleon production. The 2006 Show TV production is a separate series.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kizlar-yurdu', 'Kızlar Yurdu', 1992, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67', 'https://sinemaz.com/dizi/kizlar-yurdu-1992', ARRAY[26], 'Teleon');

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
  ('kizlar-yurdu', 'publisher-perran-kutman', 'Perran Kutman', 'actor', 'Müstesna', 'https://www.sinematurk.com/film/7524-kizlar-yurdu'),
  ('kizlar-yurdu', 'publisher-alev-koral', 'Alev Koral', 'actor', 'Müdire', 'https://www.sinematurk.com/film/7524-kizlar-yurdu'),
  ('kizlar-yurdu', 'publisher-ozdemir-han', 'Özdemir Han', 'actor', NULL, 'https://www.sinematurk.com/film/7524-kizlar-yurdu'),
  ('kizlar-yurdu', 'publisher-gunay-karadeniz', 'Günay Karadeniz', 'actor', 'Ayşen', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-yesim-sancar', 'Yeşim Sancar', 'actor', 'Özlem', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-aysin-akman', 'Ayşin Akman', 'actor', 'Pınar', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-sitare-tuna', 'Sitare Tuna', 'actor', 'Cihan', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-esra-beratligil', 'Esra Beratlıgil', 'actor', 'Bedriye', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-berna-oguzutku', 'Berna Oğuzutku', 'actor', 'Yasemin', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-aydan-kalinaga', 'Aydan Kalınağa', 'actor', 'Bilge', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-anil-dalgic', 'Anıl Dalgıç', 'actor', 'Gülseren', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-reyhan-karacan', 'Reyhan Karaçan', 'actor', 'Merve', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-meliha-savas', 'Meliha Savaş', 'actor', 'Esin', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-kartal-tibet', 'Kartal Tibet', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67'),
  ('kizlar-yurdu', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://www.sinematurk.com/film/7524-kizlar-yurdu'),
  ('kizlar-yurdu', 'publisher-ayfer-tunc', 'Ayfer Tunç', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-12-29/67')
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
