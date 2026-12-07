-- TRT archive and Filma-Cass credits. Cam Kırıkları ran for 12 episodes; a thirteenth was contracted.
-- Writing credit: https://www.toyistanbul.com/senarist/onur-sener
-- Hanımeli Sokağı credits: https://www.haber3.com/medya/hanimeli-sokagi-dizisi-basliyor-haberi-4760975
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hanimeli-sokagi', 'Hanımeli Sokağı', 2010, 'Drama', 'drama', 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798', 'https://www.youtube.com/watch?v=vygBEa-E8Lc', ARRAY[13], 'TRT 1'),
  ('cam-kiriklari', 'Cam Kırıkları', 2009, 'Drama', 'drama', 'https://filmacass.com.tr/hakkimizda/', 'https://movie-keeper.fr/tv/50317', ARRAY[12], 'TRT 1');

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
  ('hanimeli-sokagi', 'tvmaze-136756', 'Erkan Petekkaya', 'actor', NULL, 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798'),
  ('hanimeli-sokagi', 'publisher-sermiyan-midyat', 'Sermiyan Midyat', 'actor', NULL, 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798'),
  ('hanimeli-sokagi', 'publisher-gulsah-sahin', 'Gülşah Şahin', 'actor', NULL, 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798'),
  ('hanimeli-sokagi', 'publisher-safak-sezer', 'Şafak Sezer', 'actor', NULL, 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798'),
  ('hanimeli-sokagi', 'tvmaze-182522', 'Şerif Sezer', 'actor', NULL, 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798'),
  ('hanimeli-sokagi', 'tvmaze-310367', 'Hande Kazanova', 'actor', 'Gülistan', 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798'),
  ('hanimeli-sokagi', 'wikidata-q6076918', 'Murat Saraçoğlu', 'director', NULL, 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798'),
  ('hanimeli-sokagi', 'publisher-inci-ulucay', 'İnci Uluçay', 'writer', NULL, 'https://www.trtavaz.com.tr/program/hanimeli-sokagi/20798'),
  ('cam-kiriklari', 'publisher-nursel-ergin', 'Nursel Ergin', 'actor', 'Suna', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'publisher-kadir-kandemir', 'Kadir Kandemir', 'actor', 'Kadir', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'publisher-erol-tezeren', 'Erol Tezeren', 'actor', 'Mehmet', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'tvmaze-137516', 'Gazanfer Ündüz', 'actor', 'Hasan', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'tvmaze-386436', 'Sait Genay', 'actor', 'Ayhan', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'publisher-mazlum-kiper', 'Mazlum Kiper', 'actor', 'Erol', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'tvmaze-152918', 'Hakan Eratik', 'actor', 'Ahmet', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'publisher-tekin-temel', 'Tekin Temel', 'actor', 'Oğuz', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'tvmaze-128960', 'Aslı Orcan', 'actor', 'Emel', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'tvmaze-386437', 'Sema Çeyrekbaşı', 'actor', 'Saime', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'tvmaze-154210', 'İpek Tenolcay', 'actor', 'Müjgan', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'tvmaze-186343', 'Ceren Benderlioğlu', 'actor', 'Yasemin', 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'tvmaze-137988', 'Umut Kurt', 'actor', NULL, 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'publisher-omer-vargi', 'Ömer Vargı', 'director', NULL, 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'pilot-onur-tan', 'Onur Tan', 'director', NULL, 'https://filmacass.com.tr/hakkimizda/'),
  ('cam-kiriklari', 'publisher-onur-sener', 'Onur Şener', 'writer', NULL, 'https://filmacass.com.tr/hakkimizda/')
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
