-- 1974 TRT television adaptations. Literary authors are not used as screenwriter credits.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yasar-ne-yasar-ne-yasamaz-trt', 'Yaşar Ne Yaşar Ne Yaşamaz', 1974, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/hey/1974-11-27/64', 'https://www.sinemalar.com/dizi/178925/yasar-ne-yasar-ne-yasamaz', ARRAY[12]),
  ('tutun-zamani-1974', 'Tütün Zamanı', 1974, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/hey/1974-11-27/64', 'https://abis-files.istanbul.edu.tr/avesis/426c5bda-677d-484c-ab53-0908b4f34117', ARRAY[4]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed TRT identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'status', 'ended',
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('yasar-ne-yasar-ne-yasamaz-trt', 'publisher-mehmet-keskinoglu', 'Mehmet Keskinoğlu', 'actor', 'Yaşar', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-21/18'),
  ('yasar-ne-yasar-ne-yasamaz-trt', 'publisher-aydemir-akbas', 'Aydemir Akbaş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-21/18'),
  ('yasar-ne-yasar-ne-yasamaz-trt', 'publisher-levent-kirca', 'Levent Kırca', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-21/18'),
  ('yasar-ne-yasar-ne-yasamaz-trt', 'publisher-aysegul-atik', 'Ayşegül Atik', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-21/18'),
  ('yasar-ne-yasar-ne-yasamaz-trt', 'publisher-mete-inselel', 'Mete İnselel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-21/18'),
  ('yasar-ne-yasar-ne-yasamaz-trt', 'publisher-cetin-oner', 'Çetin Öner', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-21/19'),
  ('tutun-zamani-1974', 'publisher-semra-ozdamar', 'Semra Özdamar', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/178861/tutun-zamani'),
  ('tutun-zamani-1974', 'publisher-hakki-kivanc', 'Hakkı Kıvanç', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/178861/tutun-zamani'),
  ('tutun-zamani-1974', 'publisher-canan-perver', 'Canan Perver', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/178861/tutun-zamani'),
  ('tutun-zamani-1974', 'publisher-mahmut-hekimoglu', 'Mahmut Hekimoğlu', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/178861/tutun-zamani'),
  ('tutun-zamani-1974', 'publisher-raik-alniacik', 'Raik Alnıaçık', 'actor', NULL, 'https://www.sinemalar.com/oyuncular/178861/tutun-zamani'),
  ('tutun-zamani-1974', 'publisher-ahmet-pinar-trt-director', 'Ahmet Pınar', 'director', NULL, 'https://www.kameraarkasi.org/yonetmenler/ahmetpinar.html')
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
