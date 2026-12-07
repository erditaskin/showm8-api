-- Four-part TRT drama documented in the contemporary television schedule.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('duygu-cemberi', 'Duygu Çemberi', 1990, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52', ARRAY[4], 'TRT 1');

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
  ('duygu-cemberi', 'tvmaze-136850', 'Nükhet Duru', 'actor', 'Dilek', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-cuneyt-turel', 'Cüneyt Türel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-faruk-peker', 'Faruk Peker', 'actor', 'Engin', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-kerim-afsar', 'Kerim Afşar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-sibel-tan', 'Sibel Tan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-cigdem-dincay', 'Çiğdem Dinçay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-gamze-gozalan', 'Gamze Gözalan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-zeynel-karaca', 'Zeynel Karaca', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-tuncay-akca', 'Tuncay Akça', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-gulay-pinarbasi', 'Gülay Pınarbaşı', 'actor', 'Serap', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-gulsah-karaalp', 'Gülşah Karaalp', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'tvmaze-458554', 'Zerrin Arbaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-haluk-dogan', 'Haluk Doğan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-aydin-tezel', 'Aydın Tezel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-diler-sarac', 'Diler Saraç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-asuman-arsan', 'Asuman Arsan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-kutay-kokturk', 'Kutay Köktürk', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-kayhan-yildizoglu', 'Kayhan Yıldızoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-kartal-tibet', 'Kartal Tibet', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-kartal-tibet', 'Kartal Tibet', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52'),
  ('duygu-cemberi', 'publisher-hasmet-zeybek', 'Haşmet Zeybek', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-08-05/52')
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
