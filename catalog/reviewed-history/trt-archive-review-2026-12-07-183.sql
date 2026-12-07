-- Guguklu Saat covers the documented initial 13 episodes; later schedules may list reruns.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('guguklu-saat-1992', 'Guguklu Saat', 1992, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-06-06/20', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-06-06/20', ARRAY[13], 'TRT 2'),
  ('yarina-gulumsemek', 'Yarına Gülümsemek', 1991, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-04-28/6', 'https://www.kameraarkasi.org/yonetmenler/osmansinav.html', ARRAY[12], 'TRT 1');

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
  ('guguklu-saat-1992', 'tvmaze-136089', 'Zafer Ergin', 'actor', 'Edip Bey', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-06-06/20'),
  ('guguklu-saat-1992', 'publisher-deniz-gokcer', 'Deniz Gökçer', 'actor', 'Nursel Hanım', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-06-06/20'),
  ('guguklu-saat-1992', 'publisher-yeliz-tozan', 'Yeliz Tozan', 'actor', 'Eda', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-06-06/20'),
  ('guguklu-saat-1992', 'publisher-abdulhamit-avsar', 'Abdülhamit Avşar', 'director', NULL, 'https://www.kameraarkasi.org/yonetmenler/abdulhamitavsar.html'),
  ('yarina-gulumsemek', 'tvmaze-190714', 'Perihan Savaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-04-28/6'),
  ('yarina-gulumsemek', 'publisher-yilmaz-zafer', 'Yılmaz Zafer', 'actor', 'Suat', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-04-28/6'),
  ('yarina-gulumsemek', 'publisher-emin-and', 'Emin And', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-04-28/6'),
  ('yarina-gulumsemek', 'publisher-berna-lacin', 'Berna Laçin', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-04-28/6'),
  ('yarina-gulumsemek', 'pilot-osman-sinav', 'Osman Sınav', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-04-28/6'),
  ('yarina-gulumsemek', 'publisher-kenan-isik', 'Kenan Işık', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-04-28/6')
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
