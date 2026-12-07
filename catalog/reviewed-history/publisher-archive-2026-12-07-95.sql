-- Yeniden Başla episode count comes from TRT programming data cited in the study.
-- Başrolde Aşk follows the 24-episode TRT archive and its official finale: https://www.youtube.com/watch?v=lSNBfZDuqoo
-- Contemporary publicity also used higher numbers: https://www.sondakika.com/guncel/haber-basrolde-ask-dizisi-3322196/
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yeniden-basla', 'Yeniden Başla', 2011, 'Drama', 'drama', 'https://www.sinematurk.com/film/44020-yeniden-basla', 'https://www.academia.edu/43943918/TRT_Genel_M%C3%BCd%C3%BCrleri_D%C3%B6nemlerinde_Modernle%C5%9Fme_ve_Hegemonya_Ba%C4%9Flam%C4%B1nda_Tarih_Dizilerinin_D%C3%B6n%C3%BC%C5%9F%C3%BCm%C3%BC_The_Transformation_of_Historical_TV_Series_in_the_Context_of_Modernization_and_Hegemony_Under_the_Governance_of_TRT_General_Managers_', ARRAY[50], 'TRT 1'),
  ('basrolde-ask', 'Başrolde Aşk', 2011, 'Komedi', 'comedy', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/', 'https://www.tabii.com/tr/detail/8946/basrolde-ask', ARRAY[24], 'TRT 1');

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
  ('yeniden-basla', 'publisher-roksen-lulu', 'Roksen Lülü', 'actor', 'Onur', 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-basar-ugur', 'Başar Uğur', 'actor', 'Fırat', 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-ercan-demirel', 'Ercan Demirel', 'actor', 'İlyas', 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'tvmaze-152105', 'Devrim Yakut', 'actor', 'Neriman', 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-tuba-erkan', 'Tuba Erkan', 'actor', 'Özge', 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-gul-oner', 'Gül Öner', 'actor', 'Sinem', 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-erdal-karakurt', 'Erdal Karakurt', 'actor', 'Cevdet', 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-damla-cercisoglu', 'Damla Cercisoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-batuhan-sarayli', 'Batuhan Saraylı', 'actor', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-umut-gelgor', 'Umut Gelgör', 'director', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-sinem-celikkanat', 'Sinem Çelikkanat', 'director', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-gulizar-vatanlar', 'Gülizar Vatanlar', 'director', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-fulya-emek-tanrikulu', 'Fulya Emek Tanrıkulu', 'writer', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-alev-toprakoglu', 'Alev Toprakoğlu', 'writer', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-gokhan-seker', 'Gökhan Şeker', 'writer', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('yeniden-basla', 'publisher-hale-calap', 'Hale Çalap', 'writer', NULL, 'https://www.sinematurk.com/film/44020-yeniden-basla'),
  ('basrolde-ask', 'publisher-mustafa-sandal', 'Mustafa Sandal', 'actor', 'Gani Galip', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'tvmaze-129263', 'Dolunay Soysert', 'actor', 'Ceyda', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'tvmaze-126317', 'Vildan Atasever', 'actor', 'Öykü', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-erdem-yener', 'Erdem Yener', 'actor', 'Sarp Sezgin', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'tvmaze-137991', 'Mert Turak', 'actor', 'Aytek', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-akasya-asilturkmen', 'Akasya Asıltürkmen', 'actor', 'Eda', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'tvmaze-501899', 'Nevra Serezli', 'actor', 'Gönül', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-bulent-kayabas', 'Bülent Kayabaş', 'actor', 'Tahir', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-guclu-yalciner', 'Güçlü Yalçıner', 'actor', 'Sezgin', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-ali-yucel-kucuk', 'Ali Yücel Küçük', 'actor', 'Ferdi', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-hande-gurak', 'Hande Gürak', 'actor', 'Ceren', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-eylul-sena-tiryaki', 'Eylül Sena Tiryaki', 'actor', 'Kerem', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'tvmaze-136854', 'Gürgen Öz', 'actor', 'Tansel', 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-bulent-isbilen', 'Bülent İşbilen', 'director', NULL, 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'wikidata-q106189028', 'Aslı Zengin', 'writer', NULL, 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/'),
  ('basrolde-ask', 'publisher-ceren-aslan', 'Ceren Aslan', 'writer', NULL, 'https://www.tvaktuel.com/119-basrolde-ask-trt-1/')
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
