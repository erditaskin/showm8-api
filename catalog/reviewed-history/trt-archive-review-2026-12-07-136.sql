-- Three-part TRT production documented in the contemporary broadcast listings.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kurtdereli-mehmet-pehlivan', 'Kurtdereli Mehmet Pehlivan', 1988, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12', ARRAY[3], 'TRT 1');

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
  ('kurtdereli-mehmet-pehlivan', 'publisher-ahmet-ayik', 'Ahmet Ayık', 'actor', 'Kurtdereli', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', 'Adalı Halil', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-hayri-sezgin', 'Hayri Sezgin', 'actor', 'Koca Yusuf', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-huseyin-cokal', 'Hüseyin Çokal', 'actor', 'Katrancı', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-suleyman-akbayir', 'Süleyman Akbayır', 'actor', 'Gulam Rüstem', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-sabri-acar', 'Sabri Acar', 'actor', 'Kel Aliço', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-yavuz-selekman', 'Yavuz Selekman', 'actor', 'Macar Çaya', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-pembe-mutlu', 'Pembe Mutlu', 'actor', 'Kurtdereli''nin eşi', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-muge-tezman', 'Müge Tezman', 'actor', 'Lady Helen', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-hikmet-tasdemir', 'Hikmet Taşdemir', 'actor', 'Kurtdereli''nin ağabeyi', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-kadir-savun', 'Kadir Savun', 'actor', 'Helvacı İbrahim', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-tolgay-ziyal', 'Tolgay Ziyal', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12'),
  ('kurtdereli-mehmet-pehlivan', 'publisher-serap-demirkoz', 'Serap Demirköz', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-04-25/12')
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
