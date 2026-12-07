-- 1990 TRT mini series; four episodes confirmed by the original listing and TRT Nostalji finale.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('doktorlar-1990', 'Doktorlar', 1990, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4', 'https://www.youtube.com/watch?v=aOwYMXUImmc', ARRAY[4], 'TRT 1');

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
  ('doktorlar-1990', 'publisher-cuneyt-arkin', 'Cüneyt Arkın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-meral-konrat', 'Meral Konrat', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-salih-kirmizi', 'Salih Kırmızı', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-ergun-koknar', 'Ergun Köknar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-gokhan-mete', 'Gökhan Mete', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-muhip-arciman', 'Muhip Arcıman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-haluk-kurtoglu', 'Haluk Kurtoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-oktay-sozbir', 'Oktay Sözbir', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-melih-gulgen', 'Melih Gülgen', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-tarik-dursun-k', 'Tarık Dursun K.', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-cuneyt-arkin', 'Cüneyt Arkın', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-suphi-tekniker', 'Suphi Tekniker', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-aykut-duz', 'Aykut Düz', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4'),
  ('doktorlar-1990', 'publisher-hulki-saner', 'Hulki Saner', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/5/3/4')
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
