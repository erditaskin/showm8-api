-- Limon TV identifies episode 16 as the finale of the Show TV series.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yarali-yurek', 'Yaralı Yürek', 2007, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/', 'https://www.youtube.com/watch?v=maclbYFUKn0', ARRAY[16], 'Show TV');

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
  ('yarali-yurek', 'tvmaze-126317', 'Vildan Atasever', 'actor', 'Beyaz', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'tvmaze-143150', 'Serdar Özer', 'actor', 'Bulut', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'tvmaze-138003', 'Tamer Levent', 'actor', 'Tahir', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-gokhan-atalay', 'Gökhan Atalay', 'actor', 'Cemal', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-meral-oguz', 'Meral Oğuz', 'actor', 'Hasibe', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'tvmaze-466624', 'Yavuz Sepetçi', 'actor', 'İrfan', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'tvmaze-158522', 'Serpil Gül', 'actor', 'Cevriye', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'tvmaze-178467', 'Ali Çoban', 'actor', 'Rüstem', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-evrim-solmaz', 'Evrim Solmaz', 'actor', 'Elif', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-fatma-belgen', 'Fatma Belgen', 'actor', 'Elmas', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-ceyhan-golcek', 'Ceyhan Gölçek', 'actor', 'Zehra', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-mufit-aytekin', 'Müfit Aytekin', 'actor', 'Tilki Necmi', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-recep-yener', 'Recep Yener', 'actor', 'Asım Kahya', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-mustafa-turan', 'Mustafa Turan', 'actor', 'Ali Kahya', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-emin-gumuskaya', 'Emin Gümüşkaya', 'actor', 'Reşo', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'tvmaze-183853', 'Barış Bağcı', 'actor', 'Veysel', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-somer-karvan', 'Somer Karvan', 'actor', 'Mustafa', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'tvmaze-454030', 'Rafi Emeksiz', 'actor', 'Bekir', 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-ozer-kiziltan', 'Özer Kızıltan', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-celal-cimen', 'Celal Çimen', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'tvmaze-136302', 'Macit Koper', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-sevgi-saygi', 'Sevgi Saygı', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/'),
  ('yarali-yurek', 'publisher-hulya-inis', 'Hülya İniş', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/yarali-yurek/')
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
