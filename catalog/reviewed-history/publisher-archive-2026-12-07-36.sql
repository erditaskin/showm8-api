-- TRT 1 series with corroborated season counts from the 2007 lineup.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('gonul-salincagi', 'Gönül Salıncağı', 2007, 'Drama', 'drama', 'https://www.sinematurk.com/film/20426-goenuel-salincagi', 'https://sinemaz.com/dizi/gonul-salincagi', ARRAY[15], 'TRT 1'),
  ('baba-oluyorum', 'Baba Oluyorum', 2007, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/19136-baba-oluyorum', 'https://dizitakvimi.com.tr/baba-oluyorum', ARRAY[6], 'TRT 1');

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
  ('gonul-salincagi', 'publisher-ayse-sule-bilgic', 'Ayşe Şule Bilgiç', 'actor', 'Gönül', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-tufan-kirac', 'Tufan Kıraç', 'actor', 'Bayram Ali', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-206068', 'Erdal Tosun', 'actor', 'Efkar', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-480501', 'Sinan Bengier', 'actor', 'Gazanfer', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-pamela-spence', 'Pamela Spence', 'actor', 'Aslı', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-umut-temiz', 'Umut Temiz', 'actor', 'Murat', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-464932', 'Burak Sarımola', 'actor', 'Haşmet', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-201868', 'Ecem Uzun', 'actor', 'Cansu', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-137520', 'Serhat Özcan', 'actor', NULL, 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-yagiz-kucukemre', 'Yağız Küçükemre', 'actor', 'Berk Öztan', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-kayra-senocak', 'Kayra Şenocak', 'actor', 'Doktor', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-eray-babatas', 'Eray Babataş', 'actor', 'Serseri', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-303351', 'Bülent Emrah Parlak', 'actor', 'Nurol', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-burhan-ince', 'Burhan İnce', 'actor', 'Galip', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-devrim-parscan', 'Devrim Parscan', 'actor', 'Vezir', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-193591', 'Nalan Yavuz', 'actor', 'Gülsen', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-136953', 'Nur Fettahoğlu', 'actor', 'Aylin', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-ergun-kuyucu', 'Ergün Kuyucu', 'actor', 'Cemil', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-muge-oruckaptan', 'Müge Oruçkaptan', 'actor', 'Arzu', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-153670', 'Ayberk Atilla', 'actor', NULL, 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'tvmaze-417759', 'Sibel Taşçıoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-ozlem-tunca', 'Özlem Tunca', 'actor', 'Dr. Elif', 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'wikidata-q117862269', 'Şenol Sönmez', 'director', NULL, 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-ayse-sule-bilgic', 'Ayşe Şule Bilgiç', 'writer', NULL, 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('gonul-salincagi', 'publisher-gulhan-tekin', 'Gülhan Tekin', 'writer', NULL, 'https://www.sinematurk.com/film/20426-goenuel-salincagi'),
  ('baba-oluyorum', 'tvmaze-137289', 'Deniz Uğur', 'actor', 'Canan', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'tvmaze-137910', 'Hakan Yılmaz', 'actor', 'Özgür', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'tvmaze-209343', 'Ferdi Akarnur', 'actor', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-evin-esen', 'Evin Esen', 'actor', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-yildirim-ocek', 'Yıldırım Öcek', 'actor', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-kemal-kurucay', 'Kemal Kuruçay', 'actor', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-hilmi-erdem', 'Hilmi Erdem', 'actor', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'tvmaze-138446', 'Nilgün Karababa', 'actor', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'tvmaze-305171', 'Levent Ünsal', 'actor', 'Çetin', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-selma-ozkanli', 'Selma Özkanlı', 'actor', 'Sema', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-didem-guruzumcu', 'Didem Gürüzümcü', 'actor', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-ozhan-sargin', 'Özhan Sargın', 'actor', 'Nilgün', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-ozgur-sahbaz', 'Özgür Şahbaz', 'actor', 'Yaşar', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-hidayet-erdinc', 'Hidayet Erdinç', 'actor', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'tvmaze-138062', 'Esin Gündoğdu', 'actor', 'Asiye', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-abdullah-toprak', 'Abdullah Toprak', 'actor', 'Tarık', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'tvmaze-135391', 'Beyti Engin', 'actor', 'Patron', 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-ertas-uygun', 'Ertaş Uygun', 'director', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum'),
  ('baba-oluyorum', 'publisher-yasar-arak', 'Yaşar Arak', 'writer', NULL, 'https://www.sinematurk.com/film/19136-baba-oluyorum')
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
