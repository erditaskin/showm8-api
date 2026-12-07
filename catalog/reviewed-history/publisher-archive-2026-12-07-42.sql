-- Two episodes broadcast by Star TV in early 2008.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('cemberin-disinda', 'Çemberin Dışında', 2008, 'Suç', 'crime', 'https://www.sinematurk.com/film/20449-cemberin-disinda', 'https://dizitakvimi.com.tr/cemberin-disinda', ARRAY[2], 'Star TV');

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
  ('cemberin-disinda', 'tvmaze-199148', 'Sinan Tuzcu', 'actor', 'Cesur Akıncı', 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'tvmaze-101025', 'Burçin Terzioğlu', 'actor', 'Laçin Sürmen', 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'tvmaze-137852', 'Cenk Ertan', 'actor', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'tvmaze-181335', 'Durul Bazan', 'actor', 'Bedirhan Karaca', 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'tvmaze-137234', 'Engin Hepileri', 'actor', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'publisher-duygu-sen', 'Duygu Şen', 'actor', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'publisher-deniz-kurdoglu', 'Deniz Kurdoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'tvmaze-127887', 'Kenan Bal', 'actor', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'tvmaze-98165', 'Hikmet Körmükçü', 'actor', 'Sevim Akıncı', 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'publisher-zeynep-copur', 'Zeynep Çopur', 'actor', 'Cansu Sürmen', 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'publisher-belgin-erdogan', 'Belgin Erdoğan', 'actor', 'Gülbin Akova', 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'tvmaze-386437', 'Sema Çeyrekbaşı', 'actor', 'Filiz Akova', 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'tvmaze-137831', 'Merve Boluğur', 'actor', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'publisher-ilhami-adsal', 'İlhami Adsal', 'actor', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'publisher-celal-cimen', 'Celal Çimen', 'director', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda'),
  ('cemberin-disinda', 'publisher-deniz-akcay', 'Deniz Akçay', 'writer', NULL, 'https://www.sinematurk.com/film/20449-cemberin-disinda')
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
