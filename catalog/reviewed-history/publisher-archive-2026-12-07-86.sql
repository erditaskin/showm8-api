-- Kanal D lists all five episodes in a single season.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hastayim-doktor', 'Hastayım Doktor', 2002, 'Komedi', 'comedy', 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor', 'https://www.kanald.com.tr/hastayim-doktor', ARRAY[5], 'Kanal D');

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
  ('hastayim-doktor', 'tvmaze-411013', 'Mehmet Ali Erbil', 'actor', 'Talat Can', 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-seda-sayan', 'Seda Sayan', 'actor', 'Bihter Can', 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', 'Ceyda', 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-dursun-ali-sarioglu', 'Dursun Ali Sarıoğlu', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-aylin-arasil', 'Aylin Arasıl', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'tvmaze-188086', 'Şeyla Halis', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-ercument-dogan', 'Ercüment Doğan', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-enver-demirkan', 'Enver Demirkan', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-mehmet-bulduk', 'Mehmet Bulduk', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-zafer-onen', 'Zafer Önen', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-aram-gulyuz', 'Aram Gülyüz', 'director', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'pilot-gokhan-horzum', 'Gökhan Horzum', 'writer', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-muharrem-buhara', 'Muharrem Buhara', 'writer', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor'),
  ('hastayim-doktor', 'publisher-meric-ozen', 'Meriç Özen', 'writer', NULL, 'https://www.sinemalar.com/oyuncular/4031/hastayim-doktor')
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
