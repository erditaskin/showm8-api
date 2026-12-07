-- Erler Film lists all three episode totals. The contemporary broadcasts establish the dates and channels.
-- Köşe Kapmaca: https://egazete.cumhuriyet.com.tr/en/catalog/192/1996/8/23/16
-- Yapayalnız aired in 2001: https://egazete.cumhuriyet.com.tr/katalog/192/2001/9/21/14
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kose-kapmaca', 'Köşe Kapmaca', 1996, 'Komedi', 'comedy', 'https://sineevren.com/film/8068-koese-kapmaca', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[6], 'atv'),
  ('parca-pincik', 'Parça Pinçik', 2000, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=5rKwzdWLWbs', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[13], 'atv'),
  ('yapayalniz', 'Yapayalnız', 2001, 'Drama', 'drama', 'https://sineevren.com/film/7809-yapayalniz', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[4], 'atv');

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
  ('kose-kapmaca', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', 'Cemal', 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-nilgun-belgun', 'Nilgün Belgün', 'actor', 'Cemile', 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-ayten-erman', 'Ayten Erman', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'tvmaze-193551', 'Günay Karacaoğlu', 'actor', 'Handan', 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'tvmaze-188223', 'Şevket Çoruh', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'tvmaze-386436', 'Sait Genay', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-burcu-kuruz', 'Burcu Kürüz', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-murat-aktas', 'Murat Aktaş', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-mert-sengul', 'Mert Şengül', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-yucel-yakar', 'Yücel Yakar', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-gulten-ceylan', 'Gülten Ceylan', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-merih-firat', 'Merih Fırat', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-zafer-onen', 'Zafer Önen', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-fehmi-durukan', 'Fehmi Durukan', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-hale-erdogan', 'Hale Erdoğan', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-dincer-cekmez', 'Dinçer Çekmez', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-selma-ozkanli', 'Selma Özkanlı', 'actor', 'Şebnem', 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-ercument-balakoglu', 'Ercüment Balakoğlu', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-ajlan-aktug', 'Ajlan Aktuğ', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-demiray-erul', 'Demiray Erül', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-ilhan-akerman', 'İlhan Akerman', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-gaye-cankaya', 'Gaye Çankaya', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-nevzat-cankara', 'Nevzat Çankara', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-tuncer-necmioglu', 'Tuncer Necmioğlu', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-ulku-ulker', 'Ülkü Ülker', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-fikret-firtina', 'Fikret Fırtına', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-burhan-ince', 'Burhan İnce', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-yilmaz-terzioglu', 'Yılmaz Terzioğlu', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-kaya-gurel', 'Kaya Gürel', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'tvmaze-182194', 'Macit Sonkan', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-nedim-dogan', 'Nedim Doğan', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-ibrahim-kurt', 'İbrahim Kurt', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-cetin-basaran', 'Çetin Başaran', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-devrim-parscan', 'Devrim Parscan', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'tvmaze-136945', 'Halit Ergenç', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-ahmet-sendil', 'Ahmet Şendil', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-ugur-tasdemir', 'Uğur Taşdemir', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-mehmet-ozden', 'Mehmet Özden', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-mehmet-karaosmanoglu', 'Mehmet Karaosmanoğlu', 'actor', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-aram-gulyuz', 'Aram Gülyüz', 'director', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('kose-kapmaca', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://sineevren.com/film/8068-koese-kapmaca'),
  ('parca-pincik', 'publisher-dursun-ali-sarioglu', 'Dursun Ali Sarıoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'tvmaze-190301', 'Cengiz Küçükayvaz', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'tvmaze-135388', 'Sumru Yavrucuk', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-yildiz-kaplan', 'Yıldız Kaplan', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-pelinsu-pir', 'Pelinsu Pir', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'tvmaze-190300', 'Gül Onat', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'tvmaze-139222', 'Yonca Cevher', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-levent-tulek', 'Levent Tülek', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'tvmaze-136754', 'Kerem Atabeyoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-ercument-serpil', 'Ercüment Serpil', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-omer-duran', 'Ömer Duran', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-fikret-urucu', 'Fikret Urucu', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'tvmaze-137082', 'Bahtiyar Engin', 'actor', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-aram-gulyuz', 'Aram Gülyüz', 'director', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-vasif-kucukoruc', 'Vasıf Küçükoruç', 'writer', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('parca-pincik', 'publisher-kemal-kenan-ergen', 'Kemal Kenan Ergen', 'writer', NULL, 'https://www.youtube.com/watch?v=5rKwzdWLWbs'),
  ('yapayalniz', 'publisher-hakan-ural', 'Hakan Ural', 'actor', 'Oktay', 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-tugba-ozay', 'Tuğba Özay', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-faruk-peker', 'Faruk Peker', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-gul-golge', 'Gül Gölge', 'actor', 'Funda', 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-cem-bosnali', 'Cem Bosnalı', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'tvmaze-141148', 'Taner Barlas', 'actor', 'Salih', 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-bora-erdem', 'Bora Erdem', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-atilla-olgac', 'Atilla Olgaç', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-nebi-yildiz', 'Nebi Yıldız', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'tvmaze-141152', 'Aliye Uzunatağan', 'actor', 'Nermin', 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-emel-yildiz', 'Emel Yıldız', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'tvmaze-385421', 'Serhan Ernak', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-tarkan-yilmaz', 'Tarkan Yılmaz', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-neslihan-yavuzcan', 'Neslihan Yavuzcan', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-yalcin-otag', 'Yalçın Otağ', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-mursel-yaylali', 'Mürsel Yaylalı', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-nur-bal', 'Nur Bal', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-bahadir-tok', 'Bahadır Tok', 'actor', 'Cem', 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-bulent-ozkaya', 'Bülent Özkaya', 'actor', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-sahin-gok', 'Şahin Gök', 'director', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://sineevren.com/film/7809-yapayalniz'),
  ('yapayalniz', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://sineevren.com/film/7809-yapayalniz')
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
