-- Two distinct 1977 TRT comedies with episode totals from the broadcaster and period press.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('darisi-basiniza-1977', 'Darısı Başınıza', 1977, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=MVoNMwA1-BA', 'https://www.youtube.com/watch?v=ERWot2B-8EM', ARRAY[5], 'TRT 1'),
  ('evdekiler-1977', 'Evdekiler', 1977, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/milliyet2/1977-03-12/8', 'https://www.gastearsivi.com/gazete/tvde7gun/1977-03-21/27', ARRAY[3], 'TRT 1');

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
  ('darisi-basiniza-1977', 'publisher-ali-poyrazoglu', 'Ali Poyrazoğlu', 'actor', 'Ali Bekâr', 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'tvmaze-139159', 'Oya Başar', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-ali-sen', 'Ali Şen', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-zihni-goktay', 'Zihni Göktay', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-alpay-izer', 'Alpay İzer', 'actor', 'Halil', 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-ozden-ozgurdal', 'Özden Özgürdal', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-handan-adali', 'Handan Adalı', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-toto-karaca', 'Toto Karaca', 'actor', 'Güzin', 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-yuksel-gozen', 'Yüksel Gözen', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'pilot-humeyra', 'Hümeyra', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-sevil-ustekin', 'Sevil Üstekin', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-baykal-kent', 'Baykal Kent', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'tvmaze-193451', 'Orhan Aydın', 'actor', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-aydogan-ergezen', 'Aydoğan Ergezen', 'director', NULL, 'https://www.youtube.com/watch?v=MVoNMwA1-BA'),
  ('darisi-basiniza-1977', 'publisher-alpay-izer', 'Alpay İzer', 'writer', NULL, 'https://www.sinematurk.com/film/7823-darisi-basiniza/'),
  ('evdekiler-1977', 'publisher-selim-nasit-ozcan', 'Selim Naşit Özcan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1977-03-12/8'),
  ('evdekiler-1977', 'publisher-alev-sururi', 'Alev Sururi', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1977-03-12/8'),
  ('evdekiler-1977', 'publisher-gulumser-gulhan', 'Gülümser Gülhan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1977-03-12/8'),
  ('evdekiler-1977', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1977-03-12/8'),
  ('evdekiler-1977', 'publisher-belkis-dilligil', 'Belkıs Dilligil', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1977-03-12/8'),
  ('evdekiler-1977', 'publisher-gul-yalaz', 'Gül Yalaz', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1977-03-12/8'),
  ('evdekiler-1977', 'publisher-aydogan-ergezen', 'Aydoğan Ergezen', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1977-03-21/7'),
  ('evdekiler-1977', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'writer', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1977-03-12/8')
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
