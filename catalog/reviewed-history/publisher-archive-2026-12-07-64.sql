-- TRT 1 archive review. Broadcast listing: https://egazete.cumhuriyet.com.tr/en/catalog/192/2001/3/18/16
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('baykuslarin-saltanati', 'Baykuşların Saltanatı', 2000, 'Suç', 'crime', 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati', 'https://www.kameraarkasi.org/yonetmenler/tulayeratalay.html', ARRAY[13], 'TRT 1');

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
  ('baykuslarin-saltanati', 'publisher-metin-akpinar', 'Metin Akpınar', 'actor', 'Doğuhan', 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'tvmaze-122588', 'Fikret Hakan', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-nilgun-belgun', 'Nilgün Belgün', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'tvmaze-137229', 'Nurseli İdiz', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'tvmaze-182063', 'Levent Özdilek', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'tvmaze-181223', 'Kerem Alışık', 'actor', 'Sedat', 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-janset', 'Janset', 'actor', 'Kiralık katil', 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'tvmaze-134632', 'Zeynep Eronat', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-basak-koklukaya', 'Başak Köklükaya', 'actor', 'Tülay', 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-mahmut-gokgoz', 'Mahmut Gökgöz', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-alev-gurzap', 'Alev Gürzap', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'tvmaze-154210', 'İpek Tenolcay', 'actor', 'İpek', 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-ali-taygun', 'Ali Taygun', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'pilot-berkun-oya', 'Berkun Oya', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'tvmaze-137652', 'İlker Aksum', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-mumtaz-sevinc', 'Mümtaz Sevinç', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-kemal-inci', 'Kemal İnci', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'tvmaze-137260', 'Asuman Dabak', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-sibel-gokce', 'Sibel Gökçe', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-alkan-kizilirmak', 'Alkan Kızılırmak', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-deniz-tunca', 'Deniz Tunca', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-ergul-coskun', 'Ergül Coşkun', 'actor', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-haluk-comert', 'Haluk Cömert', 'actor', 'Garbis Muratyan', 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-tulay-eratalay', 'Tülay Eratalay', 'director', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati'),
  ('baykuslarin-saltanati', 'publisher-attila-ilhan', 'Attila İlhan', 'writer', NULL, 'https://www.sinematurk.com/film/7772-baykuslarin-saltanati')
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
