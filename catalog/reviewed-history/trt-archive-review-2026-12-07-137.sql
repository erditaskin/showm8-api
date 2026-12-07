-- Two 1988 TRT series documented in contemporary schedules and production records.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('once-canan', 'Önce Canan', 1988, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4', 'https://tdk.gov.tr/wp-content/uploads/2017/02/39_yitirdiklerimiz%20_%20Ahmet%20Refik%20Erduran%20_.pdf#page=2', ARRAY[13], 'TRT 1'),
  ('zipcikti', 'Zıpçıktı', 1988, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/50', ARRAY[3], 'TRT 1');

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
  ('once-canan', 'tvmaze-310165', 'Ayten Gökçer', 'actor', 'Canan', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4'),
  ('once-canan', 'tvmaze-133856', 'Çetin Tekindor', 'actor', 'Ferhat', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4'),
  ('once-canan', 'publisher-sumru-karaca', 'Sumru Karaca', 'actor', 'Sırma', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4'),
  ('once-canan', 'publisher-tomris-oguzalp', 'Tomris Oğuzalp', 'actor', 'Ziynet', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4'),
  ('once-canan', 'tvmaze-142229', 'Müge Akyamaç', 'actor', 'Naz', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4'),
  ('once-canan', 'publisher-mefharet-atalay', 'Mefharet Atalay', 'actor', 'Hayriye', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4'),
  ('once-canan', 'publisher-ertem-gorec', 'Ertem Göreç', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4'),
  ('once-canan', 'publisher-refik-erduran', 'Refik Erduran', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/7/4/4'),
  ('zipcikti', 'publisher-toto-karaca', 'Toto Karaca', 'actor', 'Atiye', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-mujdat-gezen', 'Müjdat Gezen', 'actor', 'Şaban, Ali, Temel, Faysal', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-tevfik-gelenbe', 'Tevfik Gelenbe', 'actor', 'Recep', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-bulent-kayabas', 'Bülent Kayabaş', 'actor', 'Ahmet', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'tvmaze-216119', 'Suna Selen', 'actor', 'Seniha', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-damla-gokce', 'Damla Gökçe', 'actor', 'Suna', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-ersun-kazancel', 'Ersun Kazançel', 'actor', 'Fuat', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-sevim-gelenbe', 'Sevim Gelenbe', 'actor', 'Ayşe', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-mehmet-birkiye', 'Mehmet Birkiye', 'actor', 'Erdinç', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-idil-yazgan', 'İdil Yazgan', 'actor', 'Ayla', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-gurol-gokce', 'Gürol Gökçe', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-ulku-tamer', 'Ülkü Tamer', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-ray-cooney', 'Ray Cooney', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15'),
  ('zipcikti', 'publisher-tony-hilton', 'Tony Hilton', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-07-25/15')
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
