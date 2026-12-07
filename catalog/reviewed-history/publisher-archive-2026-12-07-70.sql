-- Kanal 6 broadcasts with documented credits and unresolved episode totals.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('uc-asagi-bes-yukari', 'Üç Aşağı Beş Yukarı', 1992, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1993/3/7/10', ARRAY[0], 'Kanal 6'),
  ('burnumu-keser-misiniz', 'Burnumu Keser Misiniz?', 1992, 'Komedi', 'comedy', 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz', 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/11/7/10', ARRAY[0], 'Kanal 6');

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
  ('uc-asagi-bes-yukari', 'publisher-gaffur-uzuner', 'Gaffur Uzuner', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-ustun-asutay', 'Üstün Asutay', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'tvmaze-142229', 'Müge Akyamaç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-burcin-orhon', 'Burçin Orhon', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-hande-alkan', 'Hande Alkan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-selahattin-tasdogen', 'Selahattin Taşdöğen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-mesut-cakarli', 'Mesut Çakarlı', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-mine-senhuy', 'Mine Şenhuy', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-ahmet-bilge', 'Ahmet Bilge', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-gaffur-uzuner', 'Gaffur Uzuner', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-b-ugur-banoglu', 'B. Uğur Banoğlu', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('uc-asagi-bes-yukari', 'publisher-yilmaz-aslanturk', 'Yılmaz Aslantürk', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/25'),
  ('burnumu-keser-misiniz', 'pilot-gazanfer-ozcan', 'Gazanfer Özcan', 'actor', 'Ahmet Tuzdonarlar', 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'pilot-gonul-ulku', 'Gönül Ülkü', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-selahattin-tasdogen', 'Selahattin Taşdöğen', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-orhan-alkan', 'Orhan Alkan', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-goksel-kortay', 'Göksel Kortay', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-tolga-askiner', 'Tolga Aşkıner', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-erol-kasapoglu', 'Erol Kasapoğlu', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'tvmaze-386436', 'Sait Genay', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-riza-pekkutsal', 'Rıza Pekkutsal', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-saltuk-kaplangi', 'Saltuk Kaplangı', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-toygun-ates', 'Toygun Ateş', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-birsen-kaplangi', 'Birsen Kaplangı', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-taner-erkul', 'Taner Erkul', 'actor', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz'),
  ('burnumu-keser-misiniz', 'publisher-zihni-kucumen', 'Zihni Küçümen', 'writer', NULL, 'https://seenorio.com/tr/dizi/burnumu-keser-misiniz')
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
