-- Turkish series verified against broadcast and distribution archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('gurbet-kuslari-2008', 'Gurbet Kuşları', 2008, 'Drama', 'drama', 'https://www.sinematurk.com/film/21646-gurbet-kuslari', 'https://dergipark.org.tr/tr/download/article-file/1642461#page=8', ARRAY[3], 'atv'),
  ('komiser-nevzat-kanun-namina', 'Komiser Nevzat: Kanun Namına', 2007, 'Suç', 'crime', 'https://www.diziler.com/haber/turkiye-komiser-nevzata-kilitlenecek-675', 'https://dergipark.org.tr/tr/download/article-file/1642461#page=8', ARRAY[4], 'atv'),
  ('marziye', 'Marziye', 1998, 'Drama', 'drama', 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90', 'https://www.youtube.com/watch?v=sclmf513CQQ', ARRAY[65], 'TGRT');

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
  ('gurbet-kuslari-2008', 'publisher-rutkay-aziz', 'Rutkay Aziz', 'actor', 'Fikri', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-mirac-eronat', 'Miraç Eronat', 'actor', 'Feride', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'tvmaze-310185', 'Aytaç Arman', 'actor', 'İlyas', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'tvmaze-326260', 'Ayfer Dönmez', 'actor', 'Fatoş', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-gokhan-mumcu', 'Gökhan Mumcu', 'actor', 'Murat', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-melih-gorgun', 'Melih Görgün', 'actor', 'Selim', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-kerem-corogil', 'Kerem Corogil', 'actor', 'Kemal', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'tvmaze-141148', 'Taner Barlas', 'actor', 'Yavuz', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'tvmaze-200611', 'Ezgi Çelik', 'actor', 'Seval', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-sukru-turen', 'Şükrü Türen', 'actor', 'Engin', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'tvmaze-184704', 'Sema Öztürk', 'actor', 'Gülistan', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-kutay-kokturk', 'Kutay Köktürk', 'actor', 'Rıza', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'tvmaze-123028', 'Gülcan Arslan', 'actor', 'Ayla', 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-yusuf-kurcenli', 'Yusuf Kurçenli', 'director', NULL, 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-hatice-memis', 'Hatice Memiş', 'director', NULL, 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-yakup-uygun', 'Yakup Uygun', 'writer', NULL, 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-funda-alp', 'Funda Alp', 'writer', NULL, 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('gurbet-kuslari-2008', 'publisher-burak-zeybek', 'Burak Zeybek', 'writer', NULL, 'https://www.sinematurk.com/film/21646-gurbet-kuslari'),
  ('komiser-nevzat-kanun-namina', 'tvmaze-137235', 'Altan Erkekli', 'actor', 'Nevzat', 'https://www.diziler.com/haber/turkiye-komiser-nevzata-kilitlenecek-675'),
  ('komiser-nevzat-kanun-namina', 'tvmaze-137228', 'Pamir Pekin', 'actor', 'Ali', 'https://www.diziler.com/haber/turkiye-komiser-nevzata-kilitlenecek-675'),
  ('komiser-nevzat-kanun-namina', 'tvmaze-136760', 'Ahu Yağtu', 'actor', 'Zeynep', 'https://www.diziler.com/haber/turkiye-komiser-nevzata-kilitlenecek-675'),
  ('komiser-nevzat-kanun-namina', 'publisher-veli-celik', 'Veli Çelik', 'director', NULL, 'https://www.diziler.com/haber/turkiye-komiser-nevzata-kilitlenecek-675'),
  ('komiser-nevzat-kanun-namina', 'publisher-ahmet-umit', 'Ahmet Ümit', 'writer', NULL, 'https://www.diziler.com/haber/turkiye-komiser-nevzata-kilitlenecek-675'),
  ('marziye', 'publisher-kadir-inanir', 'Kadir İnanır', 'actor', 'Hazar Bey', 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'tvmaze-138176', 'Gülben Ergen', 'actor', 'Marziye', 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-anta-toros', 'Anta Toros', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-nilufer-aydan', 'Nilüfer Aydan', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-hilal-aslangiray', 'Hilal Aslangiray', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'tvmaze-137002', 'Ekrem Bora', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-orhan-gunsiray', 'Orhan Günşiray', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'tvmaze-310170', 'Betül Şahin', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-kuzey-vargin', 'Kuzey Vargın', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-zeynel-karaca', 'Zeynel Karaca', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-didem-taslan', 'Didem Taslan', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-levent-inanir', 'Levent İnanır', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-sevtap-parman', 'Sevtap Parman', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-sinan-divrik', 'Sinan Divrik', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-burak-gulgen', 'Burak Gülgen', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-derya-aslan', 'Derya Aslan', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-murat-soydan', 'Murat Soydan', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'tvmaze-405352', 'Zeki Ocak', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-erdogan-sicak', 'Erdoğan Sıcak', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-yakup-yavru', 'Yakup Yavru', 'actor', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-melih-gulgen', 'Melih Gülgen', 'director', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-erdogan-tokatli', 'Erdoğan Tokatlı', 'director', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-avni-kutukoglu', 'Avni Kütükoğlu', 'director', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90'),
  ('marziye', 'publisher-nuran-devres', 'Nuran Devres', 'writer', NULL, 'https://calinosentertainment.com/wp-content/uploads/2026/10/CALINOS-FORMAT-2026.pdf#page=90')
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
