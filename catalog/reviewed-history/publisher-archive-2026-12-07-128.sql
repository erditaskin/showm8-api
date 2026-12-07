-- The 1989 and 1991 broadcasts each number their episodes from 1 to 13.
-- First run finale: https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/9/30/4
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('077-hizir-servis', '077 Hızır Servis', 1989, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-05-19/24', ARRAY[13,13], 'TRT 1');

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
  ('077-hizir-servis', 'tvmaze-193603', 'Defne Yalnız', 'actor', 'Pamuk Hemşire', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-mete-sezer', 'Mete Sezer', 'actor', 'Cevat', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'tvmaze-310169', 'Süleyman Turan', 'actor', 'Reşit', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-unsal-emre', 'Ünsal Emre', 'actor', 'Levent', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-bilge-zobu', 'Bilge Zobu', 'actor', 'Enver', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-tugrul-meteer', 'Tuğrul Meteer', 'actor', 'Ömer', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-elif-onat', 'Elif Onat', 'actor', 'Gül', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-kadir-savun', 'Kadir Savun', 'actor', 'Kadir Baba', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-sedef-bediz', 'Sedef Bediz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-kemal-iskender', 'Kemal İskender', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-temel-gursu', 'Temel Gürsu', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-mete-sezer', 'Mete Sezer', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-semih-celenk', 'Semih Çelenk', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6'),
  ('077-hizir-servis', 'publisher-berrin-akdeniz', 'Berrin Akdeniz', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/2/11/6')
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
