-- Original TRT episode totals confirmed in a written parliamentary response.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('genclik-basimda-duman', 'Gençlik Başımda Duman', 2007, 'Drama', 'drama', 'https://www.sinematurk.com/film/20300-genclik-basimda-duman', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d23/c045/tbmm23045093.pdf#page=84', ARRAY[5], 'TRT 1'),
  ('sardunya-sokak', 'Sardunya Sokak', 2007, 'Drama', 'drama', 'https://dizix.com.tr/dizi/308250', 'https://www5.tbmm.gov.tr/tutanaklar/TUTANAK/TBMM/d23/c045/tbmm23045093.pdf#page=84', ARRAY[7], 'TRT 1');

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
  ('genclik-basimda-duman', 'tvmaze-204982', 'Demet Evgar', 'actor', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-tayfun-eraslan', 'Tayfun Eraslan', 'actor', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-betul-ascioglu', 'Betül Aşçıoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-harika-lafcioglu', 'Harika Lafçıoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-tanil-arayancan', 'Tanıl Arayancan', 'actor', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-yasemen-buyukagaoglu', 'Yasemen Büyükağaoğlu', 'actor', 'Aynur', 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-yigit-evgar', 'Yiğit Evgar', 'actor', 'Savaş', 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-zeynep-buse-kale', 'Zeynep Buse Kale', 'actor', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-ekrem-erdinc', 'Ekrem Erdinç', 'actor', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-korhan-yurtsever', 'Korhan Yurtsever', 'director', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-orhan-cesur', 'Orhan Cesur', 'director', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-guven-guzel-yurtsever', 'Güven Güzel Yurtsever', 'writer', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-tanil-arayancan', 'Tanıl Arayancan', 'writer', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('genclik-basimda-duman', 'publisher-korhan-yurtsever', 'Korhan Yurtsever', 'writer', NULL, 'https://www.sinematurk.com/film/20300-genclik-basimda-duman'),
  ('sardunya-sokak', 'tvmaze-137634', 'Selçuk Yöntem', 'actor', 'İrfan', 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'tvmaze-123028', 'Gülcan Arslan', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-selma-ozkanli', 'Selma Özkanlı', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-jess-molho', 'Jess Molho', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-ulku-ulker', 'Ülkü Ülker', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-sahnaz-cakiralp', 'Şahnaz Çakıralp', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'tvmaze-190301', 'Cengiz Küçükayvaz', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'tvmaze-205651', 'Dicle Alkan', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-evin-esen', 'Evin Esen', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'tvmaze-189252', 'Özcan Varaylı', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-cihan-toraman', 'Cihan Toraman', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-ozlem-ulukan', 'Özlem Ulukan', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-guliz-pilge', 'Güliz Pilge', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-burak-yuzuak', 'Burak Yüzüak', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-ugur-tasdemir', 'Uğur Taşdemir', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-ilter-akcebe', 'İlter Akçebe', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-ceren-olcayto', 'Ceren Olcayto', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-erkan-venedik', 'Erkan Venedik', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-gamze-copur', 'Gamze Çopur', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-erdem-sakalibuyuk', 'Erdem Sakalıbüyük', 'actor', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-ceyda-demir-lale', 'Ceyda Demir Lale', 'director', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-sevil-kisakurek', 'Sevil Kısakürek', 'writer', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'tvmaze-98161', 'Nergis Kumbasar', 'writer', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-hande-ocak', 'Hande Ocak', 'writer', NULL, 'https://dizix.com.tr/dizi/308250'),
  ('sardunya-sokak', 'publisher-gurhan-ozciftci', 'Gürhan Özçiftçi', 'writer', NULL, 'https://dizix.com.tr/dizi/308250')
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
