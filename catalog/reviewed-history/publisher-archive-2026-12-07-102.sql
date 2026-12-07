-- TRT 1 archive imports. The broadcaster lists finales at episodes 10 and 18.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('askin-kanunu', 'Aşkın Kanunu', 2014, 'Drama', 'drama', 'https://www.trt1.com.tr/diziler/askin-kanunu', 'https://www.trt1.com.tr/diziler/askin-kanunu/bolum', ARRAY[10], 'TRT 1'),
  ('simdi-onlar-dusunsun', 'Şimdi Onlar Düşünsün', 2014, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen', 'https://www.trt1.com.tr/diziler/simdi-onlar-dusunsun/bolum/1', ARRAY[18], 'TRT 1');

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
  ('askin-kanunu', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', 'İpek', 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-137628', 'Mustafa Üstündağ', 'actor', 'Çetin', 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'publisher-recep-yener', 'Recep Yener', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'publisher-gokcen-gokcebag', 'Gökçen Gökçebağ', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'publisher-aysenur-yazici', 'Ayşenur Yazıcı', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-136754', 'Kerem Atabeyoğlu', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-136956', 'Serkan Altunorak', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-200179', 'Bülent Şakrak', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-134643', 'Beste Bereket', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-154444', 'Öznur Serçeler', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-206257', 'Bekir Çiçekdemir', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-310187', 'Yağmur Kaşifoğlu', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-154198', 'İdil Yener', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-139224', 'Tuğçe Kumral', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-331016', 'Çağrı Şensoy', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-403449', 'Kaan Turgut', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-209873', 'Sina Özer', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-139227', 'Gözde Mutluer', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'publisher-yusuf-taha-tan', 'Yusuf Taha Tan', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'tvmaze-185342', 'Ayten Uncuoğlu', 'actor', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'wikidata-q6030160', 'Çağatay Tosun', 'director', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'publisher-sema-ali-erol', 'Sema Ali Erol', 'writer', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('askin-kanunu', 'publisher-gulden-cakir', 'Gülden Çakır', 'writer', NULL, 'https://www.trt1.com.tr/diziler/askin-kanunu'),
  ('simdi-onlar-dusunsun', 'publisher-safak-sezer', 'Şafak Sezer', 'actor', 'Aziz Keklik', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-acalya-samyeli-danoglu', 'Açalya Samyeli Danoğlu', 'actor', 'Senem', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'tvmaze-135394', 'Gökçe Özyol', 'actor', 'Pamir', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-asiye-dincsoy', 'Asiye Dinçsoy', 'actor', 'Dilek', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-ferdi-kurtuldu', 'Ferdi Kurtuldu', 'actor', 'Gürbüz', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'tvmaze-180143', 'Melis Tüzüngüç', 'actor', 'Reyhan', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'tvmaze-136301', 'Lemi Filozof', 'actor', 'Ersin', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-mehmet-ulay', 'Mehmet Ulay', 'actor', 'Aytekin', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'tvmaze-136307', 'Sennur Nogaylar', 'actor', 'Saniye', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'tvmaze-192236', 'Burçin Abdullah', 'actor', 'Ceyda', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-oya-aydogan', 'Oya Aydoğan', 'actor', 'Zinnur', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-yasemin-erkent', 'Yasemin Erkent', 'actor', 'Esma', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'tvmaze-137242', 'Tuğba Melis Türk', 'actor', 'Özge', 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-suleyman-secik', 'Süleyman Seçik', 'director', NULL, 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-bora-onur', 'Bora Onur', 'director', NULL, 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-omer-pinar', 'Ömer Pınar', 'writer', NULL, 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-alper-erze', 'Alper Erze', 'writer', NULL, 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen'),
  ('simdi-onlar-dusunsun', 'publisher-oktay-berber', 'Oktay Berber', 'writer', NULL, 'https://www.sinematurk.com/film/58294-simdi-onlar-duesuensuen')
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
