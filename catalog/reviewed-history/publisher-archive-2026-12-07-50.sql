-- Original broadcast totals based on surviving episode archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kasirga-insanlari', 'Kasırga İnsanları', 2004, 'Drama', 'drama', 'https://sineevren.com/film/8454-kasirga-insanlari', 'https://www.youtube.com/watch?v=l428guti6QU', ARRAY[10], 'Show TV'),
  ('misi', 'Misi', 2005, 'Drama', 'drama', 'https://www.sinematurk.com/film/9466-misi', 'https://sineevren.com/film/9466-misi', ARRAY[9], 'atv');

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
  ('kasirga-insanlari', 'tvmaze-136950', 'Mehmet Günsür', 'actor', 'Sinan', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', 'Cemre', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'tvmaze-136995', 'Mustafa Alabora', 'actor', 'Ömer', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-isik-yenersu', 'Işık Yenersu', 'actor', 'Mehpare', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'tvmaze-93395', 'Mehmet Kurtuluş', 'actor', 'Selçuk', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'tvmaze-127886', 'Serhat Tutumluer', 'actor', 'Alphan', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'tvmaze-221622', 'Memet Ali Alabora', 'actor', 'Önder', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-elvin-besikcioglu', 'Elvin Beşikçioğlu', 'actor', 'Deniz', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-filiz-ustun-durak', 'Filiz Üstün Durak', 'actor', 'Ada', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-cevdet-aricilar', 'Cevdet Arıcılar', 'actor', 'Metin', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'tvmaze-133947', 'Erdal Beşikçioğlu', 'actor', 'Yunus', 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-gul-erda', 'Gül Erda', 'actor', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-server-mutlu', 'Server Mutlu', 'actor', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'tvmaze-190889', 'Erdal Cindoruk', 'actor', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-burcu-tuna-uruk', 'Burcu Tuna Uruk', 'actor', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-ismet-gulsoy', 'İsmet Gülsoy', 'actor', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-alaaddin-sakar', 'Alaaddin Sakar', 'actor', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-galip-erdal', 'Galip Erdal', 'actor', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-nihat-durak', 'Nihat Durak', 'director', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('kasirga-insanlari', 'publisher-nevin-cangur', 'Nevin Cangür', 'writer', NULL, 'https://sineevren.com/film/8454-kasirga-insanlari'),
  ('misi', 'publisher-aycin-inci', 'Ayçin İnci', 'actor', 'Misi', 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'tvmaze-193445', 'Yetkin Dikinciler', 'actor', NULL, 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'tvmaze-170614', 'Bülent Alkış', 'actor', NULL, 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'publisher-aysegul-aldinc', 'Ayşegül Aldinç', 'actor', NULL, 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'tvmaze-217969', 'Engin Şenkan', 'actor', NULL, 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'tvmaze-193600', 'Hakan Bilgin', 'actor', NULL, 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'tvmaze-138431', 'Ege Aydan', 'actor', NULL, 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'publisher-nilufer-biyikli', 'Nilüfer Bıyıklı', 'actor', NULL, 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'publisher-yasar-akin', 'Yaşar Akın', 'actor', 'Selim', 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://www.sinematurk.com/film/9466-misi'),
  ('misi', 'publisher-ozgur-evren-hepturk', 'Özgür Evren Heptürk', 'writer', NULL, 'https://www.sinematurk.com/film/9466-misi')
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
