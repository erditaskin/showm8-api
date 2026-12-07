-- Kanal D identifies Yıllar Sonra episode 6 as the finale.
-- Aşk Bir Hayal finale: https://www.youtube.com/watch?v=IrvmHgmLsy0
-- atv confirms Mahinur Ergun as writer: https://www.atv.com.tr/haberler/2011/03/20/zirvenin_adresi_ask_bir_hayal
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yillar-sonra', 'Yıllar Sonra', 2011, 'Drama', 'drama', 'https://www.sinematurk.com/film/45126-yillar-sonra', 'https://www.kanald.com.tr/yillar-sonra/fragman/6-bolum-fragmani', ARRAY[6], 'Kanal D'),
  ('ask-bir-hayal', 'Aşk Bir Hayal', 2009, 'Drama', 'drama', 'https://www.sinematurk.com/film/30207-ask-bir-hayal/', 'https://sinemaz.com/dizi/ask-bir-hayal/bolumler', ARRAY[38,37], 'atv');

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
       (number + COALESCE((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('yillar-sonra', 'tvmaze-130946', 'Aydan Şener', 'actor', 'Leyla', 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'publisher-tarik-tarcan', 'Tarık Tarcan', 'actor', 'Murat', 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'tvmaze-137274', 'Burcu Kara', 'actor', 'Seda', 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'publisher-alpay-atalan', 'Alpay Atalan', 'actor', NULL, 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'publisher-munire-apaydin', 'Münire Apaydın', 'actor', 'Birsen', 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'tvmaze-136754', 'Kerem Atabeyoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'tvmaze-130947', 'Kenan Kalav', 'actor', 'Şahin', 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'tvmaze-137264', 'Elif Atakan', 'actor', 'Aslı', 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'publisher-ugur-erken', 'Uğur Erken', 'actor', NULL, 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'publisher-kaan-aypulat', 'Kaan Aypulat', 'actor', NULL, 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'publisher-emre-gonullu', 'Emre Gönüllü', 'actor', 'Ali', 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'publisher-mehmet-doganberk', 'Mehmet Doğanberk', 'actor', 'Mustafa', 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'wikidata-q6047643', 'Metin Balekoğlu', 'director', NULL, 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('yillar-sonra', 'wikidata-q6087255', 'Mahinur Ergun', 'writer', NULL, 'https://www.sinematurk.com/film/45126-yillar-sonra'),
  ('ask-bir-hayal', 'tvmaze-137622', 'Nehir Erdoğan', 'actor', 'Asmin', 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'tvmaze-138385', 'Emre Kızılırmak', 'actor', 'Altay', 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'publisher-orhan-kilic', 'Orhan Kılıç', 'actor', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'tvmaze-182194', 'Macit Sonkan', 'actor', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'tvmaze-136389', 'Nazan Diper', 'actor', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'publisher-mazlum-kiper', 'Mazlum Kiper', 'actor', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'publisher-ipek-ozkok', 'İpek Özkök', 'actor', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'publisher-edip-tutal', 'Edip Tutal', 'actor', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'wikidata-q6047643', 'Metin Balekoğlu', 'director', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'pilot-ahmet-yurdakul', 'Ahmet Yurdakul', 'writer', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/'),
  ('ask-bir-hayal', 'wikidata-q6087255', 'Mahinur Ergun', 'writer', NULL, 'https://www.sinematurk.com/film/30207-ask-bir-hayal/')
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
