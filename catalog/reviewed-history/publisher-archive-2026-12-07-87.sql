-- Erler Film confirms both episode totals: https://www.turkerinanoglu.com/tr/diziler
-- Gurbet Kadını finale: https://www.youtube.com/watch?v=QJCIBg0NZ_s
-- ŞURKAV documents the Gurbet Kadını creative team: https://files.surkav.org.tr/2/197.pdf#page=229
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kaldirim-cicegi', 'Kaldırım Çiçeği', 1996, 'Drama', 'drama', 'https://sineevren.com/film/7611-kaldirim-cicegi', 'https://www.youtube.com/watch?v=A9sG2TeUIcc', ARRAY[8], 'atv'),
  ('gurbet-kadini', 'Gurbet Kadını', 2003, 'Drama', 'drama', 'https://www.sinematurk.com/film/8384-gurbet-kadini', 'https://www.tvmaze.com/shows/80878/gurbet-kadini/episodes', ARRAY[37,38], 'Show TV');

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
       (number + COALESCE((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('kaldirim-cicegi', 'tvmaze-183237', 'Kürşat Alnıaçık', 'actor', 'Kamil', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-189196', 'Sibel Can', 'actor', 'Aslı', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-hakan-ural', 'Hakan Ural', 'actor', 'Murat', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-356765', 'Hande Ataizi', 'actor', 'Ayla', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-209334', 'Volkan Severcan', 'actor', 'Memoş', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-salih-guney', 'Salih Güney', 'actor', 'Faruk Çınar', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-138230', 'Şencan Güleryüz', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-nil-burak', 'Nil Burak', 'actor', 'Sevda', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-duygu-ankara', 'Duygu Ankara', 'actor', 'Fatma', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-nilufer-aydan', 'Nilüfer Aydan', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-tuncer-necmioglu', 'Tuncer Necmioğlu', 'actor', 'Necip', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-ekrem-dumer', 'Ekrem Dümer', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-saltuk-kaplangi', 'Saltuk Kaplangı', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-136141', 'Eda Özel', 'actor', 'Demet', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-can-basak', 'Can Başak', 'actor', 'Cemal', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-cemal-gencer', 'Cemal Gencer', 'actor', 'Yakup', 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-yasar-kutbay', 'Yaşar Kutbay', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-435279', 'Selma Kutluğ', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-toygun-ates', 'Toygun Ateş', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-386436', 'Sait Genay', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-ajlan-aktug', 'Ajlan Aktuğ', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-ani-ipekkaya', 'Ani İpekkaya', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-166068', 'Aysun Metiner', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-101025', 'Burçin Terzioğlu', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-fehmi-durguner', 'Fehmi Durguner', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-fulya-ergunes', 'Fulya Ergüneş', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-harika-hayal', 'Harika Hayal', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-mehtap-ar', 'Mehtap Ar', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-munir-kutlug', 'Münir Kutluğ', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-selahattin-guclu', 'Selahattin Güçlü', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-selma-ozkanli', 'Selma Özkanlı', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'tvmaze-170616', 'Taner Ertürkler', 'actor', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-samim-deger', 'Samim Değer', 'director', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('kaldirim-cicegi', 'publisher-serpil-akillioglu', 'Serpil Akıllıoğlu', 'writer', NULL, 'https://sineevren.com/film/7611-kaldirim-cicegi'),
  ('gurbet-kadini', 'tvmaze-310164', 'Meltem Cumbul', 'actor', 'Elif Kerimoğlu', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-fatma-girik', 'Fatma Girik', 'actor', 'Zeynep Boyatlı', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-mahmut-cevher', 'Mahmut Cevher', 'actor', 'Reşat Kerimoğlu', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'tvmaze-122587', 'Burak Hakkı', 'actor', 'Murat Kerimoğlu', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-ozgul-kavruk', 'Özgül Kavruk', 'actor', 'Zeliha Kerimoğlu', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'tvmaze-137357', 'Timuçin Esen', 'actor', 'Hakkı Boyatlı', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-mert-kilic', 'Mert Kılıç', 'actor', 'Ökkeş', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-nazan-kocak', 'Nazan Koçak', 'actor', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-bahar-akca', 'Bahar Akça', 'actor', 'İdal Boyatlı', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'tvmaze-244729', 'Ceyda Ateş', 'actor', 'Merve', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-okhan-behar', 'Okhan Behar', 'actor', 'Mert', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-halil-kizbas', 'Halil Kızbaş', 'actor', 'Mahmut Boyatlı', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-cemil-can-alkan', 'Cemil Can Alkan', 'actor', 'Cemal Boyatlı', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-caner-ozturk', 'Caner Öztürk', 'actor', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'tvmaze-138238', 'Serdar Deniz', 'actor', 'Beyto', 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-gercek-saglar', 'Gerçek Sağlar', 'actor', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-sahin-gok', 'Şahin Gök', 'director', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-melih-gulgen', 'Melih Gülgen', 'director', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'pilot-ahmet-yurdakul', 'Ahmet Yurdakul', 'writer', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-ayhan-sonyurek', 'Ayhan Sonyürek', 'writer', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-ayse-teker', 'Ayşe Teker', 'writer', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-cuneyt-bolak', 'Cüneyt Bolak', 'writer', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-serap-gazel', 'Serap Gazel', 'writer', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini'),
  ('gurbet-kadini', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://www.sinematurk.com/film/8384-gurbet-kadini')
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
