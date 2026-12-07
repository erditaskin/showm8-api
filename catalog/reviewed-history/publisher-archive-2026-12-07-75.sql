-- Show TV archive review. The surviving numbered broadcast supports episode 17. The alternative 19-episode claim has no matching numbered recording in the reviewed sources.
-- Contemporary broadcast schedule: https://egazete.cumhuriyet.com.tr/katalog/192/1996/10/24/16
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bu-sevda-bitmez', 'Bu Sevda Bitmez', 1996, 'Drama', 'drama', 'https://sineevren.com/film/7707-bu-sevda-bitmez', 'https://www.youtube.com/watch?v=oPZWfoX63GM', ARRAY[17], 'Show TV');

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
  ('bu-sevda-bitmez', 'tvmaze-137620', 'Mahsun Kırmızıgül', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-funda-barin', 'Funda Barın', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-yasemin-kosal', 'Yasemin Koşal', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-lale-oraloglu', 'Lale Oraloğlu', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-engin-inal', 'Engin İnal', 'actor', 'Mustafa Taş', 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-ismail-hakki-sunat', 'İsmail Hakkı Sunat', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'tvmaze-310169', 'Süleyman Turan', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-aydan-kalinaga', 'Aydan Kalınağa', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-levent-guner', 'Levent Güner', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-duygu-ankara', 'Duygu Ankara', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'tvmaze-189499', 'Ebru Destan', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-canan-kilic', 'Canan Kılıç', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-arzu-atalay', 'Arzu Atalay', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-hilmi-topaloglu', 'Hilmi Topaloğlu', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-garbis-gulyan', 'Garbis Gülyan', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-emrah-demirci', 'Emrah Demirci', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-riza-pekkutsal', 'Rıza Pekkutsal', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'tvmaze-136970', 'Ahenk Demir', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-jale-tekirdag', 'Jale Tekirdağ', 'actor', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez'),
  ('bu-sevda-bitmez', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'writer', NULL, 'https://sineevren.com/film/7707-bu-sevda-bitmez')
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
