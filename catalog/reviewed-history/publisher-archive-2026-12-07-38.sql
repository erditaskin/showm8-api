-- Two titles from the 2007 Star TV and atv schedules.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('cumhur-cemaat', 'Cumhur Cemaat', 2007, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/18110-cumhur-cemaat', 'https://socinety.com/tr/show/cumhur-cemaat-2007', ARRAY[15], 'Star TV'),
  ('ayda', 'Ayda', 2007, 'Drama', 'drama', 'https://www.sinematurk.com/film/19906-ayda', 'https://turkipedia.com/T%C3%BCrk_dizileri_listesi', ARRAY[4], 'atv');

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
  ('cumhur-cemaat', 'tvmaze-134633', 'Zafer Algöz', 'actor', NULL, 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'tvmaze-137260', 'Asuman Dabak', 'actor', 'Hadise', 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'tvmaze-193600', 'Hakan Bilgin', 'actor', 'Cumhur', 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'tvmaze-193447', 'Umut Oğuz', 'actor', NULL, 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'publisher-duygu-cetinkaya', 'Duygu Çetinkaya', 'actor', 'Bahar', 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'tvmaze-137266', 'Ayşen Gruda', 'actor', 'Lezize', 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'publisher-cagri-katre-turkay', 'Çağrı Katre Türkay', 'actor', 'Badem', 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'tvmaze-127884', 'Tuvana Türkay', 'actor', NULL, 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'publisher-ebru-yalcin', 'Ebru Yalçın', 'director', NULL, 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('cumhur-cemaat', 'publisher-tayfun-guneyer', 'Tayfun Güneyer', 'writer', NULL, 'https://www.sinematurk.com/film/18110-cumhur-cemaat'),
  ('ayda', 'tvmaze-417758', 'Settar Tanrıöğen', 'actor', NULL, 'https://www.sinematurk.com/film/19906-ayda'),
  ('ayda', 'tvmaze-137260', 'Asuman Dabak', 'actor', NULL, 'https://www.sinematurk.com/film/19906-ayda'),
  ('ayda', 'publisher-ayla-algan', 'Ayla Algan', 'actor', NULL, 'https://www.sinematurk.com/film/19906-ayda'),
  ('ayda', 'tvmaze-152007', 'Ufuk Özkan', 'actor', 'Nuri', 'https://www.sinematurk.com/film/19906-ayda'),
  ('ayda', 'publisher-engin-alkan', 'Engin Alkan', 'actor', NULL, 'https://www.sinematurk.com/film/19906-ayda'),
  ('ayda', 'publisher-emrah-unal', 'Emrah Ünal', 'actor', NULL, 'https://www.sinematurk.com/film/19906-ayda'),
  ('ayda', 'publisher-rasit-celikezer', 'Raşit Çelikezer', 'director', NULL, 'https://www.sinematurk.com/film/19906-ayda'),
  ('ayda', 'publisher-cetin-buyukakin', 'Çetin Büyükakın', 'writer', NULL, 'https://www.sinematurk.com/film/19906-ayda')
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
