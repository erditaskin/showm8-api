-- Erler Film and Show TV verify the episode totals.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('umut-yolculari', 'Umut Yolcuları', 2010, 'Suç', 'crime', 'https://seenorio.com/tr/dizi/umut-yolculari', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[13], 'Star TV'),
  ('roman-havasi', 'Roman Havası', 2014, 'Komedi', 'comedy', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327', 'https://www.youtube.com/watch?v=JESG4fbFHgE', ARRAY[6], 'Show TV');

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
  ('umut-yolculari', 'tvmaze-137606', 'Zuhal Olcay', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'tvmaze-193445', 'Yetkin Dikinciler', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'publisher-haluk-piyes', 'Haluk Piyes', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'tvmaze-101023', 'Sedef Avcı', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'tvmaze-170614', 'Bülent Alkış', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'publisher-sebnem-zorlu', 'Şebnem Zorlu', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'tvmaze-349594', 'Cem Kurtoğlu', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'tvmaze-136514', 'Ali İpin', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'publisher-peyker-ozcan', 'Peyker Özcan', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'publisher-gizem-yilmazcan', 'Gizem Yılmazcan', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'tvmaze-363135', 'Onur Dikmen', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'publisher-zafer-alpat', 'Zafer Alpat', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'publisher-selahattin-guclu', 'Selahattin Güçlü', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'publisher-banu-ergin', 'Banu Ergin', 'actor', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'publisher-ummu-burhan', 'Ümmü Burhan', 'director', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('umut-yolculari', 'pilot-ahmet-yurdakul', 'Ahmet Yurdakul', 'writer', NULL, 'https://seenorio.com/tr/dizi/umut-yolculari'),
  ('roman-havasi', 'tvmaze-139159', 'Oya Başar', 'actor', 'Zarife', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'tvmaze-98160', 'Levent Ülgen', 'actor', 'Haydar', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'tvmaze-193551', 'Günay Karacaoğlu', 'actor', 'Elmas', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-petek-dincoz', 'Petek Dinçöz', 'actor', 'Aslı', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-erkan-sahin', 'Erkan Şahin', 'actor', 'Kerem', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'tvmaze-142225', 'Cezmi Baskın', 'actor', 'Emin', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'tvmaze-190887', 'Lalizer Kemaloğlu', 'actor', 'Sultaniye', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'tvmaze-466477', 'Boğaç Aksoy', 'actor', 'Şahin', 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-gokhan-sahin', 'Gökhan Şahin', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-gulay-baltaci', 'Gülay Baltacı', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-mehtap-ar', 'Mehtap Ar', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-ilhan-daner', 'İlhan Daner', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-galip-erdal', 'Galip Erdal', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-mesut-izgi', 'Mesut İzgi', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-hakan-dulger', 'Hakan Dülger', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'tvmaze-181344', 'Çiğdem Aygün', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-goncagul-narli', 'Goncagül Narlı', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-hakan-arslan', 'Hakan Arslan', 'director', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-fethi-kantarci', 'Fethi Kantarcı', 'writer', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327'),
  ('roman-havasi', 'publisher-barkin-senuren', 'Barkın Şenüren', 'writer', NULL, 'https://www.showtv.com.tr/dizi/tanitim/roman-havasi/1327')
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
