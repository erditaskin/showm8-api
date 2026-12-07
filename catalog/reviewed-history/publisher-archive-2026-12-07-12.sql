-- Turkish series verified against the Kanal D and D Media archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ayri-dunyalar', 'Ayrı Dünyalar', 1997, 'Drama', 'drama', 'https://sineevren.com/film/8977-ayri-duenyalar', 'https://www.kanald.com.tr/ayri-dunyalar/bolumler/ayri-dunyalar-38-bolum', ARRAY[38], 'Kanal D'),
  ('avci-2001', 'Avcı', 2001, 'Drama', 'drama', 'https://www.beyazperde.com/diziler/dizi-23448/', 'https://www.d-media.com.tr/diziler/arsiv/avci/bolumler/avci-ilk-bolum', ARRAY[8], 'Kanal D'),
  ('melek-apartmani', 'Melek Apartmanı', 1995, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/7567-melek-apartmani/', 'https://www.kanald.com.tr/melek-apartmani/bolumler/melek-apartmani-ilk-bolum', ARRAY[13], 'Kanal D');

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
  ('ayri-dunyalar', 'publisher-ipek-tugay', 'İpek Tugay', 'actor', 'Ayşe / Fatma', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'tvmaze-98599', 'Kaan Girgin', 'actor', 'Kemal', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-banu-sagnak', 'Banu Sağnak', 'actor', 'Şule', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-murat-ilker', 'Murat İlker', 'actor', 'Ekrem', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-bulent-kayabas', 'Bülent Kayabaş', 'actor', 'Haydar', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-yildiz-kaplan', 'Yıldız Kaplan', 'actor', 'Selda', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-pinar-ozcan', 'Pınar Özcan', 'actor', 'Yeşim', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'tvmaze-432815', 'Nilgün Kasapbaşoğlu', 'actor', 'Esma', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-melahat-abbasova', 'Melahat Abbasova', 'actor', 'Zehra', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-gokhan-mete', 'Gökhan Mete', 'actor', 'İhsan', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'tvmaze-435279', 'Selma Kutluğ', 'actor', 'Suzan', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-suhan-baydar', 'Sühan Baydar', 'actor', 'Tahir', 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-kaya-ererez', 'Kaya Ererez', 'director', NULL, 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-zeki-demirkubuz', 'Zeki Demirkubuz', 'director', NULL, 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-filiz-terzi', 'Filiz Terzi', 'writer', NULL, 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('ayri-dunyalar', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://sineevren.com/film/8977-ayri-duenyalar'),
  ('avci-2001', 'tvmaze-351408', 'Toprak Sergen', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'publisher-ahmet-safak', 'Ahmet Şafak', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'publisher-yasemin-kozanoglu', 'Yasemin Kozanoğlu', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'publisher-nefise-karatay', 'Nefise Karatay', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'publisher-cem-karaca', 'Cem Karaca', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'publisher-deniz-oral', 'Deniz Oral', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'publisher-egemen-erturk', 'Egemen Ertürk', 'actor', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'publisher-ismail-gunes', 'İsmail Güneş', 'director', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'publisher-omer-lutfi-mete', 'Ömer Lütfi Mete', 'writer', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('avci-2001', 'pilot-raci-sasmaz', 'Raci Şaşmaz', 'writer', NULL, 'https://www.beyazperde.com/diziler/dizi-23448/'),
  ('melek-apartmani', 'tvmaze-413840', 'Melek Baykal', 'actor', 'Melek', 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'tvmaze-351408', 'Toprak Sergen', 'actor', 'Furkan', 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'tvmaze-137286', 'Mustafa Uğurlu', 'actor', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'publisher-ugur-kivilcim', 'Uğur Kıvılcım', 'actor', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'tvmaze-320861', 'Bedia Ener', 'actor', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'tvmaze-310374', 'İsmail İncekara', 'actor', 'Feridun', 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'publisher-filiz-coskuner', 'Filiz Coşkuner', 'actor', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'publisher-kemal-kurucay', 'Kemal Kuruçay', 'actor', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'publisher-devrim-atmaca', 'Devrim Atmaca', 'actor', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'publisher-ali-gul', 'Ali Gül', 'actor', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'publisher-recep-sari', 'Recep Sarı', 'actor', 'Sıtkı', 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'publisher-mehmet-cepic', 'Mehmet Çepiç', 'actor', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'pilot-osman-sinav', 'Osman Sınav', 'director', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/'),
  ('melek-apartmani', 'pilot-osman-sinav', 'Osman Sınav', 'writer', NULL, 'https://www.sinematurk.com/film/7567-melek-apartmani/')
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
