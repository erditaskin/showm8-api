-- TRT 1 broadcast documented in the contemporary schedule study: https://nek.istanbul.edu.tr/ekos/TEZ/45826.pdf#page=45
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('cocukluk-gunleri', 'Çocukluk Günleri', 2009, 'Drama', 'drama', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri', 'https://en.wikipedia.org/wiki/List_of_Turkish_television_series#2009', ARRAY[2], 'TRT 1');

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
  ('cocukluk-gunleri', 'publisher-arda-aydin', 'Arda Aydın', 'actor', 'Yılmaz', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'tvmaze-300184', 'Ayşen İnci', 'actor', 'Türkan', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'publisher-kerem-gokcer', 'Kerem Gökçer', 'actor', 'Adem', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'tvmaze-385422', 'Yeliz Şar', 'actor', 'Canan', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'publisher-sezai-aydin', 'Sezai Aydın', 'actor', 'Nazif', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'publisher-zeynep-irem-arslan', 'Zeynep İrem Arslan', 'actor', 'Meltem', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'publisher-fatos-sezer', 'Fatoş Sezer', 'actor', NULL, 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'publisher-fatih-altin', 'Fatih Altın', 'actor', 'Veysel', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'tvmaze-380966', 'Binnaz Ekren', 'actor', 'Düriye', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'publisher-tahir-yilmaz', 'Tahir Yılmaz', 'actor', 'Hakan', 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'tvmaze-290247', 'Duygu Keser', 'actor', NULL, 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'publisher-tulip-karamanbey', 'Tulip Karamanbey', 'director', NULL, 'https://www.sinematurk.com/film/24711-cocukluk-guenleri'),
  ('cocukluk-gunleri', 'publisher-cetin-buyukakin', 'Çetin Büyükakın', 'writer', NULL, 'https://www.sinematurk.com/film/24711-cocukluk-guenleri')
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
