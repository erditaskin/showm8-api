-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('turkmen-dugunu', 'Türkmen Düğünü', 1990, 'Drama', 'drama', 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185', 'https://egazete.cumhuriyet.com.tr/katalog/192/1990/1/1/4', ARRAY[3], 'TRT 1'),
  ('dokuzuncu-hariciye-kogusu', 'Dokuzuncu Hariciye Koğuşu', 1986, 'Drama', 'drama', 'https://www.sinemasali.com/dokuzuncu-hariciye-kogusu-1985/', 'https://www.sinemasali.com/dokuzuncu-hariciye-kogusu-1985/', ARRAY[4], 'TRT 1'),
  ('preveze-oncesi', 'Preveze Öncesi', 1982, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/10/14/4', 'https://www.gastearsivi.com/gazete/tele_magazin/1982-11-08/5', ARRAY[5], 'TRT 1'),
  ('dorduncu-murat', 'Dördüncü Murat', 1981, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/2/19/4', 'https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/1D/T0043310.pdf#page=54', ARRAY[4], 'TRT 1');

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
  ('turkmen-dugunu', 'publisher-yilmaz-zafer', 'Yılmaz Zafer', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-nilgun-bubikoglu', 'Nilgün Bubikoğlu', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-asuman-arsan', 'Asuman Arsan', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-nevin-aypar', 'Nevin Aypar', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-ece-pirim', 'Ece Pirim', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-ulku-besgul', 'Ülkü Beşgül', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-atilla-ergun', 'Atilla Ergün', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-tayfun-samhoglu', 'Tayfun Şamhoğlu', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-zerrin-caldiran', 'Zerrin Çaldıran', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-guzin-coragan', 'Güzin Çorağan', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-fatma-murat', 'Fatma Murat', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-yasar-ozveri', 'Yaşar Özveri', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-erdogan-akduman', 'Erdoğan Akduman', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-faruk-savun', 'Faruk Savun', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-nalan-ugur', 'Nalan Uğur', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-bahadir-tok', 'Bahadır Tok', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-mehmet-inci', 'Mehmet İnci', 'actor', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-adem-ayral', 'Adem Ayral', 'director', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-adem-ayral', 'Adem Ayral', 'writer', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('turkmen-dugunu', 'publisher-ali-yuruk', 'Ali Yürük', 'writer', NULL, 'https://www.trtavaz.com.tr/program/nostalji-kusagi-turkmen-dugunu/2185'),
  ('dokuzuncu-hariciye-kogusu', 'publisher-oguz-tunc', 'Oğuz Tunç', 'actor', 'Safa', 'https://www.sinemasali.com/dokuzuncu-hariciye-kogusu-1985/'),
  ('dokuzuncu-hariciye-kogusu', 'tvmaze-98161', 'Nergis Kumbasar', 'actor', 'Nüzhet', 'https://www.sinemasali.com/dokuzuncu-hariciye-kogusu-1985/'),
  ('dokuzuncu-hariciye-kogusu', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', NULL, 'https://www.sinemasali.com/dokuzuncu-hariciye-kogusu-1985/'),
  ('dokuzuncu-hariciye-kogusu', 'publisher-agah-hun', 'Agâh Hün', 'actor', NULL, 'https://www.sinemasali.com/dokuzuncu-hariciye-kogusu-1985/'),
  ('dokuzuncu-hariciye-kogusu', 'publisher-salih-diriklik', 'Salih Diriklik', 'director', NULL, 'https://www.sinemasali.com/dokuzuncu-hariciye-kogusu-1985/'),
  ('dokuzuncu-hariciye-kogusu', 'publisher-salih-diriklik', 'Salih Diriklik', 'writer', NULL, 'https://www.sinemasali.com/dokuzuncu-hariciye-kogusu-1985/'),
  ('preveze-oncesi', 'publisher-suha-tuna', 'Süha Tuna', 'actor', 'Barbaros Hayrettin Paşa', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/10/14/4'),
  ('preveze-oncesi', 'publisher-mustafa-iktu', 'Mustafa İktu', 'actor', 'Andrea Doria', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/10/14/4'),
  ('preveze-oncesi', 'publisher-tanju-sarman', 'Tanju Şarman', 'actor', 'Turgut Reis', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/10/14/4'),
  ('preveze-oncesi', 'publisher-turgut-ozatay', 'Turgut Özatay', 'actor', 'Fernando de Gonzaga', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/10/14/4'),
  ('preveze-oncesi', 'publisher-zeki-tuney', 'Zeki Tüney', 'actor', 'Murat Paşa', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/10/14/4'),
  ('preveze-oncesi', 'publisher-metin-erksan', 'Metin Erksan', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/10/14/4'),
  ('preveze-oncesi', 'publisher-metin-erksan', 'Metin Erksan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/10/14/4'),
  ('dorduncu-murat', 'tvmaze-205630', 'Cihan Ünal', 'actor', 'Sultan Murat', 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/2/19/4'),
  ('dorduncu-murat', 'tvmaze-310165', 'Ayten Gökçer', 'actor', 'Kösem Sultan', 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/2/19/4'),
  ('dorduncu-murat', 'publisher-lutfu-seyfullah', 'Lütfü Seyfullah', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/2/19/4'),
  ('dorduncu-murat', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/2/19/4'),
  ('dorduncu-murat', 'publisher-turan-oflazoglu', 'Turan Oflazoğlu', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1981/2/19/4')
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
