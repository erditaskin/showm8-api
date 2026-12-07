-- Two 1985 TRT serials documented in the contemporary press.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hasan-ile-sirin', 'Hasan ile Şirin', 1985, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4', ARRAY[4], 'TRT 1'),
  ('kirik-hayatlar-1985', 'Kırık Hayatlar', 1985, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5', ARRAY[4], 'TRT 1');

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
  ('hasan-ile-sirin', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', 'Hasan', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-sibel-egemen', 'Sibel Egemen', 'actor', 'Şirin', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', 'Daniş', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-suna-pekuysal', 'Suna Pekuysal', 'actor', 'Kamelya', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-zihni-goktay', 'Zihni Göktay', 'actor', 'İsmail', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', 'Eşref', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-hayri-caner', 'Hayri Caner', 'actor', 'Reşat', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-sezai-alptekin', 'Sezai Alptekin', 'actor', 'Nevzat', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-reha-yurdakul', 'Reha Yurdakul', 'actor', 'Abdi', 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-turgut-savas', 'Turgut Savaş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-neriman-koksal', 'Neriman Köksal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-ferdi-atuner', 'Ferdi Atuner', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-zeki-alpan', 'Zeki Alpan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-hulusi-kentmen', 'Hulusi Kentmen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-ihsan-dizdar', 'İhsan Dizdar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-unal-gurel', 'Ünal Gürel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-nesrin-cetinel', 'Nesrin Çetinel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'tvmaze-310169', 'Süleyman Turan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-tolgay-ziyal', 'Tolgay Ziyal', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('hasan-ile-sirin', 'publisher-burhan-bolan', 'Burhan Bolan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/5/23/4'),
  ('kirik-hayatlar-1985', 'tvmaze-206256', 'Arsen Gürzap', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5'),
  ('kirik-hayatlar-1985', 'tvmaze-137236', 'Ahmet Levendoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5'),
  ('kirik-hayatlar-1985', 'publisher-alev-sezer', 'Alev Sezer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5'),
  ('kirik-hayatlar-1985', 'publisher-dikmen-sezer', 'Dikmen Sezer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5'),
  ('kirik-hayatlar-1985', 'tvmaze-386437', 'Sema Çeyrekbaşı', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5'),
  ('kirik-hayatlar-1985', 'tvmaze-189502', 'Güler Ökten', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5'),
  ('kirik-hayatlar-1985', 'publisher-gul-erda', 'Gül Erda', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5'),
  ('kirik-hayatlar-1985', 'publisher-emin-gerceker', 'Emin Gerçeker', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5'),
  ('kirik-hayatlar-1985', 'publisher-erol-cankaya', 'Erol Çankaya', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1985/3/27/5')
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
