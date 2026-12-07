-- Published series verified during the remaining digital catalog review.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('tozkoparan-iskender-sir', 'Tozkoparan İskender: Sır', 2024, 'Fantastik', 'fantasy', 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir', 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir', ARRAY[10], 'tabii'),
  ('yalniz-kalpler', 'Yalnız Kalpler', 2023, 'Drama', 'drama', 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi', 'https://www.nowtv.com.tr/Yalniz-Kalpler/bolumler', ARRAY[100], 'NOW'),
  ('kadere-karsi', 'Kadere Karşı', 2022, 'Drama', 'drama', 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1', 'https://www.youtube.com/watch?v=kdKqBHZ5IlQ', ARRAY[40], 'TV8'),
  ('dunya-hali', 'Dünya Hali', 2021, 'Komedi', 'comedy', 'https://www.trt1.com.tr/diziler/dunya-hali', 'https://www.trt1.com.tr/diziler/dunya-hali/bolum', ARRAY[20], 'TRT 1'),
  ('acemi-anneler', 'Acemi Anneler', 2020, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/anneler/', 'https://www.castmedya.net/projeler/arsiv/anneler/', ARRAY[165], 'TRT 1');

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
  ('tozkoparan-iskender-sir', 'tvmaze-163938', 'Çağan Efe Ak', 'actor', 'İskender', 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir'),
  ('tozkoparan-iskender-sir', 'publisher-yagiz-kilinc', 'Yağız Kılınç', 'actor', 'Sinan', 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir'),
  ('tozkoparan-iskender-sir', 'publisher-tuana-naz-tiryaki', 'Tuana Naz Tiryaki', 'actor', 'Asya', 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir'),
  ('tozkoparan-iskender-sir', 'publisher-deniz-erayvaz', 'Deniz Erayvaz', 'actor', 'Arda', 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir'),
  ('tozkoparan-iskender-sir', 'publisher-sevval-aldirmaz', 'Şevval Aldırmaz', 'actor', 'Baykuş', 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir'),
  ('tozkoparan-iskender-sir', 'publisher-sevki-es', 'Şevki Es', 'director', NULL, 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir'),
  ('tozkoparan-iskender-sir', 'publisher-selin-arapkirli', 'Selin Arapkirli', 'writer', NULL, 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir'),
  ('tozkoparan-iskender-sir', 'pilot-caner-guler', 'Caner Güler', 'writer', NULL, 'https://www.tabii.com/tr/detail/409302/tozkoparan-iskender-sir'),
  ('yalniz-kalpler', 'publisher-nusret-senay', 'Nusret Şenay', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-ozlem-boyaci', 'Özlem Boyacı', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-nermin-ugur', 'Nermin Uğur', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-mehtap-oztepe', 'Mehtap Öztepe', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-sena-sahin', 'Sena Şahin', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'tvmaze-166071', 'Taygun Sungar', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-elif-gulhan', 'Elif Gülhan', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-furkan-kapsiz', 'Furkan Kapsız', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-bengu-gurses', 'Bengü Gürses', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-serkan-melikoglu', 'Serkan Melikoğlu', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-dilek-bozkurt', 'Dilek Bozkurt', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-ezel-salik', 'Ezel Salık', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-yasemin-citak', 'Yasemin Çıtak', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-elmas-evsen-topcuoglu', 'Elmas Evşen Topçuoğlu', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-ceylin-ece-kavurkaci', 'Ceylin Ece Kavurkacı', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-ayca-ozvardar', 'Ayça Özvardar', 'actor', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-cevriye-demir', 'Cevriye Demir', 'director', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('yalniz-kalpler', 'publisher-eylem-akin', 'Eylem Akın', 'writer', NULL, 'https://www.nowtv.com.tr/Yalniz-Kalpler/bilgi'),
  ('kadere-karsi', 'tvmaze-412343', 'Emine Ün', 'actor', 'Sultan', 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'tvmaze-152918', 'Hakan Eratik', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-nur-erkul', 'Nur Erkul', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'tvmaze-427231', 'Gökçem Çoban', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'tvmaze-492680', 'Oktay Ekinci', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-gozde-mukavelat', 'Gözde Mukavelat', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-derin-ince', 'Derin İnce', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'tvmaze-385884', 'Berk Artıran', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'tvmaze-138179', 'Yeşim Alıç', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'tvmaze-189252', 'Özcan Varaylı', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'tvmaze-209343', 'Ferdi Akarnur', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-nadir-ersoy', 'Nadir Ersoy', 'actor', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-canan-celik', 'Canan Çelik', 'director', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-gurcan-mete-sener', 'Gürcan Mete Şener', 'director', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-serap-ozgur-gulin', 'Serap Özgür Gülin', 'writer', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-tunahan-civelek', 'Tunahan Civelek', 'writer', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-berna-eren-kaygun', 'Berna Eren Kaygun', 'writer', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-hazel-sevim-unsal', 'Hazel Sevim Ünsal', 'writer', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-nejdet-erdem', 'Nejdet Erdem', 'writer', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('kadere-karsi', 'publisher-serhat-erekinci', 'Serhat Erekinci', 'writer', NULL, 'https://beta.tv8.com.tr/kadere-karsi/tum-bolumler?page=1'),
  ('dunya-hali', 'tvmaze-150642', 'Caner Şahin', 'actor', 'Sinan', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-pelin-abay', 'Pelin Abay', 'actor', 'Kıvılcım', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'tvmaze-467939', 'Ozan Çelik', 'actor', 'Azim', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'tvmaze-136763', 'Tolga Tekin', 'actor', 'Güven', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'tvmaze-409865', 'Hakan Emre Ünal', 'actor', 'Vural', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'tvmaze-377712', 'Mert Denizmen', 'actor', 'Yüksel', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-selin-hasar', 'Selin Hasar', 'actor', 'Zeynep', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'tvmaze-381461', 'Ayfer Tokatlı', 'actor', 'Fulya', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-huseyin-elmalipinar', 'Hüseyin Elmalıpınar', 'actor', 'Halis', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-mekin-sezer', 'Mekin Sezer', 'actor', 'Kutlucan', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-adnan-basar', 'Adnan Başar', 'actor', 'Talat', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-nasit-ozcan', 'Naşit Özcan', 'actor', 'Burhan', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'tvmaze-405352', 'Zeki Ocak', 'actor', 'Namık', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'tvmaze-462135', 'Eray Kaman', 'actor', 'İnan', 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-osman-nail-dogan', 'Osman Nail Doğan', 'director', NULL, 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-murad-zaloglu', 'Murad Zaloğlu', 'director', NULL, 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-idris-meydi', 'İdris Meydi', 'writer', NULL, 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-osman-nail-dogan', 'Osman Nail Doğan', 'writer', NULL, 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-murat-kaman', 'Murat Kaman', 'writer', NULL, 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'publisher-cem-tuncer', 'Cem Tuncer', 'writer', NULL, 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('dunya-hali', 'tvmaze-462135', 'Eray Kaman', 'writer', NULL, 'https://www.trt1.com.tr/diziler/dunya-hali'),
  ('acemi-anneler', 'publisher-merve-ucer', 'Merve Üçer', 'actor', 'Nil Şengör Ateş', 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-begum-topcu-turay', 'Begüm Topçu Turay', 'actor', 'Sevda Yılmaz', 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-melis-yildiran', 'Melis Yıldıran', 'actor', 'Beyza', 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-yagmur-ozturk', 'Yağmur Öztürk', 'actor', 'Ceren Yurtsoy', 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'tvmaze-475365', 'Berk Bakioğlu', 'actor', 'Kemal Ateş', 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-cantug-turay', 'Cantuğ Turay', 'actor', 'Tarık Yurtsoy', 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-tolga-akman', 'Tolga Akman', 'actor', 'Murat', 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-onder-atakanli', 'Önder Atakanlı', 'actor', 'Orhan Yılmaz', 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-gursel-ates', 'Gürsel Ateş', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-mihriban-sahin', 'Mihriban Şahin', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-berguzar-demiroglu', 'Bergüzar Demiroğlu', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-buket-caglar-cartil', 'Buket Çağlar Çartıl', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-baran-yildirim', 'Baran Yıldırım', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/anneler/'),
  ('acemi-anneler', 'publisher-merve-atesoglu', 'Merve Ateşoğlu', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/anneler/')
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
