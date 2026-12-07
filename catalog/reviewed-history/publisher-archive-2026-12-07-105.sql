-- TRT archive series: first seasons end at original episodes 41 and 34.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('baba-candir', 'Baba Candır', 2015, 'Komedi', 'comedy', 'https://mfyapim.com/tv_shows/baba-candir/', 'https://www.trt1.com.tr/diziler/baba-candir/bolum/1', ARRAY[41,25], 'TRT 1'),
  ('boyle-bitmesin', 'Böyle Bitmesin', 2012, 'Drama', 'drama', 'https://www.youtube.com/watch?v=hymDjNHia_4', 'https://www.tabii.com/tr/detail/8346/boyle-bitmesin', ARRAY[34,35], 'TRT 1');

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
       (number + COALESCE((SELECT SUM(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('baba-candir', 'tvmaze-417758', 'Settar Tanrıöğen', 'actor', 'Salih', 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'tvmaze-180143', 'Melis Tüzüngüç', 'actor', 'Ceylan', 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'tvmaze-480039', 'Tülay Bursa', 'actor', NULL, 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'tvmaze-190296', 'Uraz Kaygılaroğlu', 'actor', 'Haluk', 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'tvmaze-462161', 'Berna Koraltürk', 'actor', 'Ece', 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'tvmaze-209295', 'Özgün Karaman', 'actor', 'Emrecan', 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'tvmaze-380961', 'Tolga Pancaroğlu', 'actor', 'Egemen', 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'publisher-dila-bayrak', 'Dila Bayrak', 'actor', NULL, 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'publisher-selda-ozbek', 'Selda Özbek', 'actor', 'Müge', 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'wikidata-q109058142', 'Yusuf Pirhasan', 'director', NULL, 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'publisher-murat-onbul', 'Murat Onbul', 'director', NULL, 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'wikidata-q116587025', 'Emre Kabakuşak', 'director', NULL, 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'wikidata-q111040980', 'Çağrı Bayrak', 'director', NULL, 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('baba-candir', 'publisher-tayfun-guneyer', 'Tayfun Güneyer', 'writer', NULL, 'https://mfyapim.com/tv_shows/baba-candir/'),
  ('boyle-bitmesin', 'tvmaze-372081', 'Nergis Öztürk', 'actor', 'Nisa', 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'tvmaze-138526', 'Yeliz Kuvancı', 'actor', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'tvmaze-183857', 'Cemal Toktaş', 'actor', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'tvmaze-137848', 'Tomris İncer', 'actor', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'tvmaze-310373', 'Adnan Biricik', 'actor', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'tvmaze-300184', 'Aysen İnci', 'actor', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'publisher-pinar-goktas', 'Pınar Göktaş', 'actor', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'wikidata-q116587025', 'Emre Kabakuşak', 'director', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'publisher-serkan-kaya', 'Serkan Kaya', 'director', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'publisher-hakan-inan', 'Hakan İnan', 'director', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'wikidata-q1973576', 'Necati Şahin', 'writer', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4'),
  ('boyle-bitmesin', 'publisher-derya-kara', 'Derya Kara', 'writer', NULL, 'https://www.youtube.com/watch?v=hymDjNHia_4')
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
