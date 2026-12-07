-- Published series verified during the remaining digital catalog review.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bizim-okul', 'Bizim Okul', 2013, 'Komedi', 'comedy', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor', 'https://www.atv.com.tr/bizim-okul/7-bolum/izle', ARRAY[7], 'atv'),
  ('bizim-yenge', 'Bizim Yenge', 2011, 'Komedi', 'comedy', 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx', 'https://www.kanald.com.tr/bizimyenge/ozetler/18-bolum', ARRAY[18], 'Kanal D'),
  ('anneler-ile-kizlari', 'Anneler ile Kızları', 2011, 'Drama', 'drama', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari/bolumler', ARRAY[13], 'Star TV');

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
  ('bizim-okul', 'tvmaze-137626', 'Zeki Alasya', 'actor', 'Ayfer', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'tvmaze-142225', 'Cezmi Baskın', 'actor', 'Şevket', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'tvmaze-98160', 'Levent Ülgen', 'actor', 'Ziya', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'publisher-pinar-aydin', 'Pınar Aydın', 'actor', 'Elif', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'tvmaze-410501', 'Tülin Oral', 'actor', 'Müşerref', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'tvmaze-192520', 'Cem Davran', 'actor', 'Altan', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'publisher-gizem-erman-soysaldi', 'Gizem Erman Soysaldı', 'actor', 'Dilara', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'publisher-gulay-baltaci', 'Gülay Baltacı', 'actor', 'Gözde', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'tvmaze-209334', 'Volkan Severcan', 'actor', 'Selim', 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'publisher-yasar-seriner', 'Yaşar Seriner', 'director', NULL, 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-okul', 'publisher-resul-ertas', 'Resul Ertaş', 'writer', NULL, 'https://www.atv.com.tr/diziler/2013/01/14/bizim-okulda-yeni-bir-ders-yili-basliyor'),
  ('bizim-yenge', 'tvmaze-137397', 'Şebnem Bozoklu', 'actor', 'Filiz', 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'tvmaze-137652', 'İlker Aksum', 'actor', 'Bahri', 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'tvmaze-123019', 'Tülin Özen', 'actor', 'Zeyno', 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'tvmaze-193445', 'Yetkin Dikinciler', 'actor', 'Adem', 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'publisher-aydin-bulut', 'Aydın Bulut', 'director', NULL, 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'publisher-nihan-kucukural', 'Nihan Küçükural', 'writer', NULL, 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'publisher-sertac-ergin', 'Sertaç Ergin', 'writer', NULL, 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'publisher-kerim-ceylan', 'Kerim Ceylan', 'writer', NULL, 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'publisher-aysen-teker', 'Ayşen Teker', 'writer', NULL, 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('bizim-yenge', 'publisher-fikret-bekler', 'Fikret Bekler', 'writer', NULL, 'https://www.kanald.com.tr/bizimyenge/ozetler/bizim-yenge/2515.aspx'),
  ('anneler-ile-kizlari', 'tvmaze-136757', 'Ebru Özkan', 'actor', 'Defne', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'tvmaze-137851', 'Feride Çetin', 'actor', 'Gülizar', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'publisher-levent-uzumcu', 'Levent Üzümcü', 'actor', 'Kerem', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'tvmaze-138387', 'Ozan Çobanoğlu', 'actor', 'Ömer', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'tvmaze-190323', 'Hüseyin Soysalan', 'actor', 'Ali', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'publisher-hurol-hikmet', 'Hürol Hikmet', 'actor', NULL, 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'publisher-dilsad-bozyigit', 'Dilşad Bozyiğit', 'actor', 'Pınar', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'tvmaze-406390', 'Hülya Şen', 'actor', 'Feride', 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'tvmaze-98165', 'Hikmet Körmükçü', 'actor', NULL, 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'publisher-ergun-kuyucu', 'Ergun Kuyucu', 'actor', NULL, 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'publisher-hakan-arslan', 'Hakan Arslan', 'director', NULL, 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'publisher-seval-bozkurt', 'Seval Bozkurt', 'writer', NULL, 'https://www.startv.com.tr/dizi/anneler-ile-kizlari'),
  ('anneler-ile-kizlari', 'publisher-leyla-karaloglu', 'Leyla Karaloğlu', 'writer', NULL, 'https://www.startv.com.tr/dizi/anneler-ile-kizlari')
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
