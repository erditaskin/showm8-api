-- Five episodes from the 2007 Show TV summer schedule.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hayat-apartmani', 'Hayat Apartmanı', 2007, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/19892-hayat-apartmani', 'https://dizitakvimi.com.tr/hayat-apartmani', ARRAY[5], 'Show TV');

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
  ('hayat-apartmani', 'tvmaze-98160', 'Levent Ülgen', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'tvmaze-136750', 'Zeyno Günenç', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-erkan-tasdogen', 'Erkan Taşdöğen', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'tvmaze-136305', 'Ali Düşenkalkar', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-selin-dilmen', 'Selin Dilmen', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-yalcin-guzelce', 'Yalçın Güzelce', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-gamze-gozalan', 'Gamze Gözalan', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-ozlem-sarac', 'Özlem Saraç', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'tvmaze-186343', 'Ceren Benderlioğlu', 'actor', 'Figen', 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'tvmaze-138229', 'Mehmetcan Mincinözlü', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-kerem-poyraz-kayaalp', 'Kerem Poyraz Kayaalp', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-tugce-tanis', 'Tuğçe Tanış', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-murat-taygur', 'Murat Taygur', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-gamze-demirbilek', 'Gamze Demirbilek', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-halil-balkanlar', 'Halil Balkanlar', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-jeyan-mahfi-tozum', 'Jeyan Mahfi Tözüm', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'tvmaze-134656', 'Ahmet Mümtaz Taylan', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-mehmet-tokat', 'Mehmet Tokat', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-erdinc-dincer', 'Erdinç Dinçer', 'actor', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-atilla-cengiz', 'Atilla Cengiz', 'director', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-hudaverdi-yavuz', 'Hüdaverdi Yavuz', 'director', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'pilot-caner-guler', 'Caner Güler', 'writer', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-mufit-can-sacinti', 'Müfit Can Saçıntı', 'writer', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani'),
  ('hayat-apartmani', 'publisher-yilmaz-okumus', 'Yılmaz Okumuş', 'writer', NULL, 'https://www.sinematurk.com/film/19892-hayat-apartmani')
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
