-- Show TV archive review. Episode totals follow secondary archive listings. Individual dates and season boundaries remain unverified.
-- Sonbahar Kadınları writers: https://egazete.cumhuriyet.com.tr/en/catalog/4234/2008/8/15/19
-- Original broadcast: https://egazete.cumhuriyet.com.tr/katalog/192/1998/10/8/14
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sonbahar-kadinlari', 'Sonbahar Kadınları', 1998, 'Drama', 'drama', 'https://sineevren.com/film/9061-sonbahar-kadinlari', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1999/9/23/16', ARRAY[13], 'Show TV'),
  ('ana-kuzusu-1997', 'Ana Kuzusu', 1997, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/7620-ana-kuzusu', 'https://www.change.org/p/show-tv-90-l%C4%B1-y%C4%B1llardaki-dizilerini-youtube-a-y%C3%BCklesin-showtv', ARRAY[54], 'Show TV');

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
  ('sonbahar-kadinlari', 'tvmaze-152973', 'Özge Özder', 'actor', 'Hayal', 'https://sineevren.com/film/9061-sonbahar-kadinlari'),
  ('sonbahar-kadinlari', 'publisher-adviye-ozturk', 'Adviye Öztürk', 'actor', 'Deniz', 'https://sineevren.com/film/9061-sonbahar-kadinlari'),
  ('sonbahar-kadinlari', 'tvmaze-136382', 'Cem Emüler', 'actor', 'Hakan', 'https://sineevren.com/film/9061-sonbahar-kadinlari'),
  ('sonbahar-kadinlari', 'publisher-nursen-girginkoc', 'Nurşen Girginkoç', 'actor', NULL, 'https://sineevren.com/film/9061-sonbahar-kadinlari'),
  ('sonbahar-kadinlari', 'tvmaze-133861', 'Zerrin Tekindor', 'actor', 'Şermin', 'https://sineevren.com/film/9061-sonbahar-kadinlari'),
  ('sonbahar-kadinlari', 'publisher-nihat-alanur', 'Nihat Alanur', 'director', NULL, 'https://sineevren.com/film/9061-sonbahar-kadinlari'),
  ('sonbahar-kadinlari', 'tvmaze-158522', 'Serpil Gül', 'writer', NULL, 'https://sineevren.com/film/9061-sonbahar-kadinlari'),
  ('sonbahar-kadinlari', 'publisher-sevgi-gul', 'Sevgi Gül', 'writer', NULL, 'https://sineevren.com/film/9061-sonbahar-kadinlari'),
  ('ana-kuzusu-1997', 'publisher-onder-acikalin', 'Önder Açıkalın', 'actor', 'Lütfü', 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'tvmaze-137266', 'Ayşen Gruda', 'actor', 'Cevriye Hanım', 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'tvmaze-190714', 'Perihan Savaş', 'actor', 'Selma', 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-munir-ozkul', 'Münir Özkul', 'actor', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-osman-gidisoglu', 'Osman Gidişoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-selma-ozkanli', 'Selma Özkanlı', 'actor', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-abide-savasci', 'Abide Savaşçı', 'actor', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-cemal-colak', 'Cemal Çolak', 'actor', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-meral-kucukerol', 'Meral Küçükerol', 'actor', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-bulent-ozdural', 'Bülent Özdural', 'director', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-avni-kutukoglu', 'Avni Kütükoğlu', 'director', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu'),
  ('ana-kuzusu-1997', 'publisher-kandemir-konduk', 'Kandemir Konduk', 'writer', NULL, 'https://www.sinematurk.com/film/7620-ana-kuzusu')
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
