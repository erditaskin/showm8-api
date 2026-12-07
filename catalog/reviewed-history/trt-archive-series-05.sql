-- TRT's 1974 productions. The Sinekli Bakkal adaptation has no verified screenwriter credit.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('evler-evler-1974', 'Evler Evler', 1974, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1974/10/3/6', 'https://www.sinemalar.com/film/178859/evler-evler', ARRAY[3]),
  ('sinekli-bakkal-1974', 'Sinekli Bakkal', 1974, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/524923', 'https://www.tabii.com/tr/detail/524923', ARRAY[6]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed TRT identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'status', 'ended',
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       CASE WHEN slug = 'evler-evler-1974' AND number = 2 THEN 'Usanmak' ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('evler-evler-1974', 'publisher-aziz-rutkay', 'Aziz Rutkay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1974/10/3/6'),
  ('evler-evler-1974', 'publisher-emel-ceviren', 'Emel Çeviren', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1974/10/3/6'),
  ('evler-evler-1974', 'publisher-samil-altan', 'Şamil Altan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1974/10/3/6'),
  ('evler-evler-1974', 'publisher-bulent-ozdural', 'Bülent Özdural', 'director', NULL, 'https://www.sinemalar.com/film/178859/evler-evler'),
  ('evler-evler-1974', 'publisher-ismet-kuntay', 'İsmet Küntay', 'writer', NULL, 'https://www.sinemalar.com/film/178859/evler-evler'),
  ('sinekli-bakkal-1974', 'publisher-savas-dincel', 'Savaş Dinçel', 'actor', NULL, 'https://www.tabii.com/tr/detail/524923'),
  ('sinekli-bakkal-1974', 'publisher-elif-t-colok', 'Elif T. Çölok', 'actor', NULL, 'https://www.tabii.com/tr/detail/524923'),
  ('sinekli-bakkal-1974', 'publisher-hasmet-zeybek', 'Haşmet Zeybek', 'actor', NULL, 'https://www.tabii.com/tr/detail/524923'),
  ('sinekli-bakkal-1974', 'publisher-necmi-oy', 'Necmi Oy', 'actor', NULL, 'https://www.tabii.com/tr/detail/524923'),
  ('sinekli-bakkal-1974', 'publisher-ejder-akisik', 'Ejder Akışık', 'actor', NULL, 'https://www.tabii.com/tr/detail/524923'),
  ('sinekli-bakkal-1974', 'publisher-ayberk-colok', 'Ayberk Çölok', 'director', NULL, 'https://www.tabii.com/tr/detail/524923')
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
