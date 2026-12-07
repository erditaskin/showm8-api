-- TRT archive imports. Bulutların Ötesi season two starts at original episode 8.
-- https://www.beyazperde.com/haberler/diziler/haberler-53119/
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bulutlarin-otesi', 'Bulutların Ötesi', 2012, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/', 'https://www.flickr.com/photos/trtkurumsal/7850236666', ARRAY[7,6], 'TRT 1'),
  ('acemi-muezzin', 'Acemi Müezzin', 2009, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=wmZ4reuARaA', 'https://www.youtube.com/watch?v=nMOjonhYNpI', ARRAY[4], 'TRT 1');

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
  ('bulutlarin-otesi', 'tvmaze-137288', 'Yavuz Bingöl', 'actor', 'Bekir Aksu', 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'tvmaze-138789', 'Ece Uslu', 'actor', 'Elif', 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'tvmaze-348145', 'Kerem Arslanoğlu', 'actor', 'Fatih', 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'publisher-hakki-erkok', 'Hakkı Erkök', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'publisher-nur-erkul', 'Nur Erkul', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'tvmaze-417759', 'Sibel Taşçıoğlu', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'publisher-emre-torun', 'Emre Törün', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'publisher-kerem-yagci', 'Kerem Yağcı', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'publisher-volkan-demirok', 'Volkan Demirok', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'publisher-esra-yuce', 'Esra Yüce', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'publisher-murat-beceral', 'Murat Beceral', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'wikidata-q6076918', 'Murat Saraçoğlu', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'wikidata-q25476061', 'Sadullah Şentürk', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('bulutlarin-otesi', 'publisher-ozgur-evren-hepturk', 'Özgür Evren Heptürk', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bulutlarin-otesi/'),
  ('acemi-muezzin', 'pilot-onur-unlu', 'Onur Ünlü', 'director', NULL, 'https://www.youtube.com/watch?v=nMOjonhYNpI'),
  ('acemi-muezzin', 'tvmaze-137988', 'Umut Kurt', 'actor', 'Ali', 'https://www.youtube.com/watch?v=wmZ4reuARaA'),
  ('acemi-muezzin', 'tvmaze-139018', 'Selen Seyven', 'actor', 'Zeynep', 'https://www.youtube.com/watch?v=wmZ4reuARaA'),
  ('acemi-muezzin', 'tvmaze-134658', 'Köksal Engür', 'actor', NULL, 'https://www.youtube.com/watch?v=wmZ4reuARaA'),
  ('acemi-muezzin', 'publisher-sebnem-sonmez', 'Şebnem Sönmez', 'actor', 'Tevhide', 'https://www.youtube.com/watch?v=wmZ4reuARaA'),
  ('acemi-muezzin', 'tvmaze-169348', 'Emine Umar', 'actor', NULL, 'https://www.youtube.com/watch?v=wmZ4reuARaA'),
  ('acemi-muezzin', 'tvmaze-189658', 'Burak Altay', 'actor', NULL, 'https://www.youtube.com/watch?v=wmZ4reuARaA'),
  ('acemi-muezzin', 'publisher-aylin-calap', 'Aylin Çalap', 'actor', NULL, 'https://www.youtube.com/watch?v=wmZ4reuARaA'),
  ('acemi-muezzin', 'tvmaze-310370', 'İstemi Betil', 'actor', NULL, 'https://www.youtube.com/watch?v=wmZ4reuARaA'),
  ('acemi-muezzin', 'publisher-funda-alp', 'Funda Alp', 'writer', NULL, 'https://www.youtube.com/watch?v=wmZ4reuARaA')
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

-- Also complete the director credit when replayed after the initial cast import.
UPDATE app_reference
SET value = jsonb_set(value, '{acemi-muezzin}', (value->'acemi-muezzin') ||
  jsonb_build_array(jsonb_build_object('id', 'pilot-onur-unlu', 'name', 'Onur Ünlü',
    'kind', 'director', 'source', 'https://www.youtube.com/watch?v=nMOjonhYNpI')))
WHERE name = 'credits' AND value ? 'acemi-muezzin'
  AND NOT (value->'acemi-muezzin') @> '[{"kind":"director","name":"Onur Ünlü"}]'::jsonb;

COMMIT;
