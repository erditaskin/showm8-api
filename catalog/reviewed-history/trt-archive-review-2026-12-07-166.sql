-- İtirazım Var: two aired Perry Mason adaptations. The other two were announced, then shelved.
-- https://www.gastearsivi.com/gazete/tvde7gun/1983-12-12/25
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('itirazim-var-1983', 'İtirazım Var', 1983, 'Suç', 'crime', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/2/24/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/11/4', ARRAY[2], 'TRT 1');

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.year = p.year AND s.title IN (p.title, 'Merdiven', 'Kurt ve Kuzu'))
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
       CASE number WHEN 1 THEN 'Merdiven' WHEN 2 THEN 'Kurt ve Kuzu' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('itirazim-var-1983', 'publisher-kerim-afsar', 'Kerim Afşar', 'actor', 'Perry Mason', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/2/24/4'),
  ('itirazim-var-1983', 'publisher-alev-baymur', 'Alev Baymur', 'actor', 'Della Street', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/11/4'),
  ('itirazim-var-1983', 'tvmaze-310371', 'Baykal Saran', 'actor', 'Stanley', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/2/24/4'),
  ('itirazim-var-1983', 'tvmaze-137235', 'Altan Erkekli', 'actor', 'Gery', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/2/24/4'),
  ('itirazim-var-1983', 'tvmaze-182546', 'Metin Coşkun', 'actor', 'Komiser', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/2/24/4'),
  ('itirazim-var-1983', 'tvmaze-113569', 'Tarık Ünlüoğlu', 'actor', 'Paul Strake', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/11/4'),
  ('itirazim-var-1983', 'tvmaze-172074', 'Burak Sergen', 'actor', 'Loring Lamont', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/11/4'),
  ('itirazim-var-1983', 'tvmaze-98164', 'Ferdi Merter', 'actor', 'Yargıç', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/11/4'),
  ('itirazim-var-1983', 'publisher-deniz-karslioglu', 'Deniz Karslıoğlu', 'actor', 'Nancy Arlene', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/12/11/4'),
  ('itirazim-var-1983', 'publisher-ayhan-onal', 'Ayhan Önal', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/2/24/4'),
  ('itirazim-var-1983', 'publisher-ayhan-onal', 'Ayhan Önal', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1983/2/24/4')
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
