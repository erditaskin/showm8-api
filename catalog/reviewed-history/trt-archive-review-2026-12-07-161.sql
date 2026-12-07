-- 1981 TRT adaptation. A contemporary retrospective confirms all four episodes aired.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kayip-araniyor-1981', 'Kayıp Aranıyor', 1981, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4', 'https://www.gastearsivi.com/gazete/tele_magazin/1981-12-07/5', ARRAY[4], 'TRT 1');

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
  ('kayip-araniyor-1981', 'publisher-safa-onal', 'Safa Önal', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-nurhan-damcioglu', 'Nurhan Damcıoğlu', 'actor', 'Nevin', 'https://www.gastearsivi.com/gazete/milliyet2/1981-11-19/10'),
  ('kayip-araniyor-1981', 'publisher-orcun-sonat', 'Orçun Sonat', 'actor', 'Cemal', 'https://www.gastearsivi.com/gazete/milliyet2/1981-11-19/10'),
  ('kayip-araniyor-1981', 'publisher-hulusi-kentmen', 'Hulusi Kentmen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-kadir-savun', 'Kadir Savun', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-renan-fosforoglu', 'Renan Fosforoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-atilla-ergun', 'Atilla Ergün', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-dincer-cekmez', 'Dinçer Çekmez', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-nihat-aybars', 'Nihat Aybars', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-leman-akcatepe', 'Leman Akçatepe', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-faruk-gunugur', 'Faruk Günuğur', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-necip-tekce', 'Necip Tekçe', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-seref-cokseker', 'Şeref Çokşeker', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-yasar-guner', 'Yaşar Güner', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-yasar-sener', 'Yaşar Şener', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-osman-caglar', 'Osman Çağlar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4'),
  ('kayip-araniyor-1981', 'publisher-osman-ates', 'Osman Ateş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/11/12/4')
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
