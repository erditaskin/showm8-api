-- The three-part 1989 TRT adaptation of the Kent Players stage production.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kucuk-mutluluklar-1989', 'Küçük Mutluluklar', 1989, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-07-09/11', ARRAY[3], 'TRT 1');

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
  ('kucuk-mutluluklar-1989', 'publisher-yildiz-kenter', 'Yıldız Kenter', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'publisher-sukran-gungor', 'Şükran Güngör', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'tvmaze-190300', 'Gül Onat', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'publisher-mehmet-birkiye', 'Mehmet Birkiye', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'tvmaze-189502', 'Güler Ökten', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'publisher-sevinc-kipcak', 'Sevinç Kıpçak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'publisher-zihni-kucumen', 'Zihni Küçümen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'tvmaze-197121', 'Can Kolukısa', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'publisher-filiz-bozkurt', 'Filiz Bozkurt', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1989-07-13/15'),
  ('kucuk-mutluluklar-1989', 'publisher-julide-kural', 'Jülide Kural', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1989-07-13/15'),
  ('kucuk-mutluluklar-1989', 'publisher-engin-alkan', 'Engin Alkan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1989-07-13/15'),
  ('kucuk-mutluluklar-1989', 'publisher-celal-kirinoglu', 'Celal Kırınoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1989-07-13/15'),
  ('kucuk-mutluluklar-1989', 'publisher-ugur-erkir', 'Uğur Erkır', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7'),
  ('kucuk-mutluluklar-1989', 'publisher-john-patrick', 'John Patrick', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1989/7/13/7')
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
