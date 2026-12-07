-- TRT 1 archive review. Cast and director: https://www.youtube.com/watch?v=fqz8Pm1q9-E
-- Writing credits and additional cast: https://sineevren.com/film/8429-dikkat-bebek-var
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('dikkat-bebek-var', 'Dikkat Bebek Var', 2000, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var', 'https://www.magazinturkiye.com/dizi/dikkat-bebek-var-2488', ARRAY[20,19], 'TRT 1');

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
  ('dikkat-bebek-var', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', 'Yasemin', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-98599', 'Kaan Girgin', 'actor', 'Alper', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-mustafa-baris-bey', 'Mustafa Barış Bey', 'actor', 'Barış', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-mahmut-gokgoz', 'Mahmut Gökgöz', 'actor', 'Tarık Bey', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-152403', 'İdil Fırat', 'actor', 'Demet', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-193586', 'Kerem Kupacı', 'actor', 'Aykut', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-hakan-altuntas', 'Hakan Altuntaş', 'actor', 'Bahadır', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-136516', 'Aylin Kabasakal', 'actor', 'Ebru', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-dogan-bavli', 'Doğan Bavli', 'actor', NULL, 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-munir-akca', 'Münir Akça', 'actor', NULL, 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-nihal-menzil', 'Nihal Menzil', 'actor', NULL, 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-138678', 'Bülent İnal', 'actor', 'Recep', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-137628', 'Mustafa Üstündağ', 'actor', 'Zeki', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-akasya-asilturkmen', 'Akasya Asıltürkmen', 'actor', 'Süheyla', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-435279', 'Selma Kutluğ', 'actor', 'Sevinç', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-ihsan-devrim', 'İhsan Devrim', 'actor', 'Abdülvahim Dede', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-tekin-temel', 'Tekin Temel', 'actor', 'Babür', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-209341', 'Süleyman Yağcı', 'actor', 'Süleyman', 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-haluk-bener', 'Haluk Bener', 'director', NULL, 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'tvmaze-185834', 'Necmi Yapıcı', 'writer', NULL, 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var'),
  ('dikkat-bebek-var', 'publisher-ozgur-evren-hepturk', 'Özgür Evren Heptürk', 'writer', NULL, 'https://www.tabii.com/tr/detail/8970/dikkat-bebek-var')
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
