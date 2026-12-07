-- Two 1987 TRT productions. Büyük Koşu uses the aired two-part pilot.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('mesela-muzaffer', 'Mesela Muzaffer', 1987, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=NyctGdvIYQI', 'https://sinetopya.com/club/dizi/53029-mesela-muzaffer', ARRAY[10], 'TRT 1'),
  ('buyuk-kosu', 'Büyük Koşu', 1987, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/5/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-04-13/6', ARRAY[2], 'TRT 1');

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
  ('mesela-muzaffer', 'publisher-ahmet-gulhan', 'Ahmet Gülhan', 'actor', 'Muzaffer', 'https://www.youtube.com/watch?v=NyctGdvIYQI'),
  ('mesela-muzaffer', 'publisher-leyla-onder', 'Leyla Önder', 'actor', NULL, 'https://www.youtube.com/watch?v=NyctGdvIYQI'),
  ('mesela-muzaffer', 'publisher-lale-belkis', 'Lale Belkıs', 'actor', NULL, 'https://www.youtube.com/watch?v=NyctGdvIYQI'),
  ('mesela-muzaffer', 'publisher-engin-inal', 'Engin İnal', 'actor', 'Osman', 'https://www.youtube.com/watch?v=NyctGdvIYQI'),
  ('mesela-muzaffer', 'publisher-fatos-celik', 'Fatoş Çelik', 'actor', NULL, 'https://www.youtube.com/watch?v=NyctGdvIYQI'),
  ('mesela-muzaffer', 'publisher-fatos-sezer', 'Fatoş Sezer', 'actor', NULL, 'https://www.youtube.com/watch?v=NyctGdvIYQI'),
  ('mesela-muzaffer', 'publisher-oksal-pekmezoglu', 'Oksal Pekmezoğlu', 'director', NULL, 'https://www.youtube.com/watch?v=NyctGdvIYQI'),
  ('mesela-muzaffer', 'publisher-artun-yeres', 'Artun Yeres', 'director', NULL, 'https://com.com.tr/dizi/mesela-muzaffer'),
  ('mesela-muzaffer', 'publisher-oya-yuce', 'Oya Yüce', 'writer', NULL, 'https://www.youtube.com/watch?v=NyctGdvIYQI'),
  ('buyuk-kosu', 'publisher-korhan-abay', 'Korhan Abay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/5/4'),
  ('buyuk-kosu', 'publisher-sedef-ecer', 'Sedef Ecer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/5/4'),
  ('buyuk-kosu', 'publisher-halit-akcatepe', 'Halit Akçatepe', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/5/4'),
  ('buyuk-kosu', 'publisher-selma-sonat', 'Selma Sonat', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/5/4'),
  ('buyuk-kosu', 'publisher-altug-yucel', 'Altuğ Yücel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/5/4'),
  ('buyuk-kosu', 'publisher-korhan-abay', 'Korhan Abay', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/5/4'),
  ('buyuk-kosu', 'publisher-korhan-abay', 'Korhan Abay', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/5/4')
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
