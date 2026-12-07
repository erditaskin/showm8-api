-- Turkish series verified against the atv archive.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('cesur-hemsire', 'Cesur Hemşire', 2013, 'Komedi', 'comedy', 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor', 'https://www.atv.com.tr/cesur-hemsire/9-bolum/izle', ARRAY[9], 'atv'),
  ('aldirma-gonul', 'Aldırma Gönül', 2013, 'Komedi', 'comedy', 'https://www.atv.com.tr/aldirma-gonul/hakkinda', 'https://www.atv.com.tr/aldirma-gonul/9-bolum/izle', ARRAY[9], 'atv'),
  ('bir-gunah-gibi', 'Bir Günah Gibi', 2011, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/', 'https://www.atv.com.tr/bir-gunah-gibi/4-bolum/izle', ARRAY[4], 'atv'),
  ('asagi-yukari-yemislililer', 'Aşağı Yukarı Yemişlililer', 2011, 'Komedi', 'comedy', 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda', 'https://www.atv.com.tr/asagi-yukari-yemislililer/8-bolum/izle', ARRAY[8], 'atv');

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
  ('cesur-hemsire', 'tvmaze-137910', 'Hakan Yılmaz', 'actor', 'Cesur', 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'tvmaze-137397', 'Şebnem Bozoklu', 'actor', 'Ceyda', 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'tvmaze-201850', 'Fırat Doğruloğlu', 'actor', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'publisher-tulug-cizgen', 'Tuluğ Çizgen', 'actor', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'tvmaze-201858', 'Çağlar Çorumlu', 'actor', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'publisher-sezai-aydin', 'Sezai Aydın', 'actor', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'tvmaze-98154', 'Fatma Toptaş', 'actor', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'tvmaze-385422', 'Yeliz Şar', 'actor', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'publisher-bora-onur', 'Bora Onur', 'director', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'publisher-haluk-ozenc', 'Haluk Özenç', 'writer', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('cesur-hemsire', 'publisher-gulsen-okumus', 'Gülşen Okumuş', 'writer', NULL, 'https://www.atv.com.tr/haberler/2013/11/26/cesur-hemsire-basliyor'),
  ('aldirma-gonul', 'tvmaze-201865', 'Şahin Irmak', 'actor', 'Mahir', 'https://www.atv.com.tr/aldirma-gonul/hakkinda'),
  ('aldirma-gonul', 'tvmaze-123019', 'Tülin Özen', 'actor', 'Gönül', 'https://www.atv.com.tr/aldirma-gonul/hakkinda'),
  ('aldirma-gonul', 'tvmaze-152919', 'Yeşim Ceren Bozoğlu', 'actor', NULL, 'https://www.atv.com.tr/aldirma-gonul/hakkinda'),
  ('aldirma-gonul', 'tvmaze-201858', 'Çağlar Çorumlu', 'actor', NULL, 'https://www.atv.com.tr/aldirma-gonul/hakkinda'),
  ('aldirma-gonul', 'tvmaze-123018', 'Nadir Sarıbacak', 'actor', NULL, 'https://www.atv.com.tr/aldirma-gonul/hakkinda'),
  ('aldirma-gonul', 'tvmaze-136755', 'Bülent Seyran', 'actor', NULL, 'https://www.atv.com.tr/aldirma-gonul/hakkinda'),
  ('aldirma-gonul', 'pilot-hakan-algul', 'Hakan Algül', 'director', NULL, 'https://www.atv.com.tr/aldirma-gonul/hakkinda'),
  ('aldirma-gonul', 'publisher-ruya-iscileri', 'Rüya İşçileri', 'writer', NULL, 'https://www.atv.com.tr/aldirma-gonul/hakkinda'),
  ('bir-gunah-gibi', 'tvmaze-137897', 'Özge Borak', 'actor', 'Benan', 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'tvmaze-136956', 'Serkan Altunorak', 'actor', 'Suat', 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'tvmaze-136233', 'Hande Soral', 'actor', 'Figen', 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'tvmaze-122587', 'Burak Hakkı', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'tvmaze-137275', 'İlhan Şeşen', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'publisher-gul-oguz', 'Gül Oğuz', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'publisher-atilla-cengiz', 'Atilla Cengiz', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'publisher-nuray-uslu', 'Nuray Uslu', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'publisher-ayca-mutlugil', 'Ayça Mutlugil', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('bir-gunah-gibi', 'publisher-arzu-birol', 'Arzu Birol', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-gunah-gibi/'),
  ('asagi-yukari-yemislililer', 'tvmaze-201865', 'Şahin Irmak', 'actor', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'tvmaze-236179', 'Büşra Pekin', 'actor', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'tvmaze-303351', 'Bülent Emrah Parlak', 'actor', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'publisher-murat-eken', 'Murat Eken', 'actor', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'publisher-gulhan-tekin', 'Gülhan Tekin', 'actor', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'publisher-burcu-gonder', 'Burcu Gönder', 'actor', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'publisher-sahin-altug', 'Şahin Altuğ', 'director', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'tvmaze-303351', 'Bülent Emrah Parlak', 'writer', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'tvmaze-236179', 'Büşra Pekin', 'writer', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'publisher-gulhan-tekin', 'Gülhan Tekin', 'writer', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'publisher-murat-eken', 'Murat Eken', 'writer', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda'),
  ('asagi-yukari-yemislililer', 'tvmaze-201865', 'Şahin Irmak', 'writer', NULL, 'https://www.atv.com.tr/asagi-yukari-yemislililer/hakkinda')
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
