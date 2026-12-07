-- September 1983 first broadcast. This production is sometimes listed under its production year.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('dost-eller', 'Dost Eller', 1983, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/milliyet2/1983-09-01/13', 'https://www.gastearsivi.com/gazete/tvde7gun/1983-10-03/27', ARRAY[4], 'TRT 1');

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.title = p.title AND s.year IN (1982, 1983))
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
  ('dost-eller', 'tvmaze-142225', 'Cezmi Baskın', 'actor', 'Necmi Çavuş', 'https://www.gastearsivi.com/gazete/tele_magazin/1983-08-29/15'),
  ('dost-eller', 'tvmaze-182194', 'Macit Sonkan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-08-29/15'),
  ('dost-eller', 'publisher-ahmet-somers', 'Ahmet Somers', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-08-29/15'),
  ('dost-eller', 'publisher-omer-ugur', 'Ömer Uğur', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-08-29/15'),
  ('dost-eller', 'publisher-kubilay-karslioglu', 'Kubilay Karslıoğlu', 'actor', 'Yakup', 'https://www.gastearsivi.com/gazete/tele_magazin/1983-08-29/15'),
  ('dost-eller', 'publisher-nevzat-cankara', 'Nevzat Cankara', 'actor', 'Serdar', 'https://www.gastearsivi.com/gazete/tele_magazin/1983-08-29/15'),
  ('dost-eller', 'publisher-mehmet-buyukagaoglu', 'Mehmet Büyükağaoğlu', 'actor', 'Astsubay Halit', 'https://www.gastearsivi.com/gazete/tele_magazin/1983-08-29/15'),
  ('dost-eller', 'publisher-gurol-tombul', 'Gürol Tombul', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1983-08-29/15'),
  ('dost-eller', 'publisher-behzat-uygur', 'Behzat Uygur', 'actor', NULL, 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/8A/B672D0A7-3BCE-334A-9530-DF703077F2CE.pdf#page=88'),
  ('dost-eller', 'publisher-faruk-kalkan', 'Faruk Kalkan', 'director', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1983-09-01/13'),
  ('dost-eller', 'publisher-vasfi-uckan', 'Vasfi Uçkan', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1983-10-03/27')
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
