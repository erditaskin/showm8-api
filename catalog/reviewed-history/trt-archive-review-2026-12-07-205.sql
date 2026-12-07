-- Partial episode inventories. Historical broadcast runs extend beyond the documented counts.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('dunya-hali-1991', 'Dünya Hali', 1991, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1991/9/8/6', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-08/17', ARRAY[4], 'TRT 1'),
  ('tatli-carsamba', 'Tatlı Çarşamba', 1980, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/milliyet2/1980-01-23/8', 'https://www.dizidoktoru.com/saglik-olsun-siz-bozulmayin', ARRAY[11,1], 'TRT 1'),
  ('ana-1991', 'Ana', 1991, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-06-13/83', 'https://www.youtube.com/watch?v=Jon7Qh4-nnc', ARRAY[30], 'Star TV');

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
         'episodeCoverage', 'partial', 'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       CASE WHEN slug = 'dunya-hali-1991' AND season = 1 AND number = 1 THEN 'Nikâh Fotoğrafı' ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('dunya-hali-1991', 'publisher-sema-yunak', 'Sema Yunak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/6/29/10'),
  ('dunya-hali-1991', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/6/29/10'),
  ('dunya-hali-1991', 'publisher-ani-ipekkaya', 'Ani İpekkaya', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/6/29/10'),
  ('dunya-hali-1991', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/6/29/10'),
  ('dunya-hali-1991', 'tvmaze-137626', 'Zeki Alasya', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('dunya-hali-1991', 'publisher-sulhi-dolek', 'Sulhi Dölek', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-07-14/16'),
  ('dunya-hali-1991', 'publisher-ahmet-onel', 'Ahmet Önel', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1992/7/27/10'),
  ('tatli-carsamba', 'publisher-suna-pekuysal', 'Suna Pekuysal', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-10-27/12'),
  ('tatli-carsamba', 'publisher-aysegul-atik', 'Ayşegül Atik', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-10-27/12'),
  ('tatli-carsamba', 'publisher-ali-atik', 'Ali Atik', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tele_magazin/1980-10-27/12'),
  ('tatli-carsamba', 'publisher-ali-atik', 'Ali Atik', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1980-03-24/35'),
  ('tatli-carsamba', 'publisher-aydogan-ergezen', 'Aydoğan Ergezen', 'director', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1981-12-07/10'),
  ('ana-1991', 'tvmaze-137266', 'Ayşen Gruda', 'actor', 'Ana', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-aykut-oray', 'Aykut Oray', 'actor', 'Şehmuz', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-dursun-ali-sagiroglu', 'Dursun Ali Sağıroğlu', 'actor', 'Kel Behzat', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-leyla-somer', 'Leyla Somer', 'actor', 'Leyla', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-demir-noyan', 'Demir Noyan', 'actor', 'Jilet', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-haluk-ozenc', 'Haluk Özenç', 'actor', 'Akif', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-oktay-guzeloglu', 'Oktay Güzeloğlu', 'actor', 'Vites', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-yasar-kurt', 'Yaşar Kurt', 'actor', 'Aslan Yürekli', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-oguz-yalcin', 'Oğuz Yalçın', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21'),
  ('ana-1991', 'publisher-kandemir-konduk', 'Kandemir Konduk', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-10-03/21')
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
