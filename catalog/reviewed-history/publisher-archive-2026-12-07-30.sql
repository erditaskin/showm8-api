-- Turkish series verified against production and broadcast archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('gece-sesleri', 'Gece Sesleri', 2008, 'Drama', 'drama', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288', 'https://dergipark.org.tr/tr/download/article-file/1642461#page=8', ARRAY[26], 'Show TV'),
  ('esref-saati', 'Eşref Saati', 2007, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon', 'https://www.youtube.com/watch?v=G7l-8NiCUvQ', ARRAY[28,11], 'Show TV'),
  ('genis-zamanlar', 'Geniş Zamanlar', 2007, 'Drama', 'drama', 'https://setem.org.tr/uyeler/mahinur-ergun/', 'https://dergipark.org.tr/tr/download/article-file/1642461#page=8', ARRAY[22], 'Star TV'),
  ('guldunya', 'Güldünya', 2009, 'Drama', 'drama', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707', ARRAY[5], 'Star TV');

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
       (number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('gece-sesleri', 'tvmaze-189247', 'İsmail Hacıoğlu', 'actor', 'Yağız Haksever', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'tvmaze-126317', 'Vildan Atasever', 'actor', 'Aslı Diner', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'tvmaze-137625', 'Özgür Çevik', 'actor', 'Seyhan Akalın', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'tvmaze-135997', 'Nurşim Demir', 'actor', 'Sultan Ortaçlı', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'publisher-jale-aylanc', 'Jale Aylanç', 'actor', 'Satı Taşan', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'publisher-sinan-pekinton', 'Sinan Pekinton', 'actor', 'Nedim Ortaçlı', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'tvmaze-138684', 'Ebru Aykaç', 'actor', 'Rengigül Sayın', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'publisher-ozlem-baskaya', 'Özlem Başkaya', 'actor', 'Ziynet Pekcan', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'tvmaze-136986', 'Evrim Alasya', 'actor', 'Neslihan', 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'publisher-cemal-san', 'Cemal Şan', 'director', NULL, 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'wikidata-q21524972', 'Deniz Akçay Katıksız', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('gece-sesleri', 'publisher-onur-ugras', 'Onur Uğraş', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/gece-sesleri-288'),
  ('esref-saati', 'tvmaze-137288', 'Yavuz Bingöl', 'actor', 'Kara Eşref', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'tvmaze-193445', 'Yetkin Dikinciler', 'actor', 'Sarı Eşref', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'tvmaze-137897', 'Özge Borak', 'actor', 'Reyhan', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'tvmaze-310187', 'Yağmur Kaşifoğlu', 'actor', 'Ceylan', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'tvmaze-137499', 'Şebnem Dönmez', 'actor', 'Feraye', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'tvmaze-138677', 'Serkan Ercan', 'actor', 'Hayati', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'tvmaze-134660', 'Ali Atay', 'actor', 'Sebati', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'tvmaze-136967', 'Bilge Şen', 'actor', 'Şadiye', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'publisher-volkan-demirok', 'Volkan Demirok', 'actor', 'Gürbüz', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'publisher-ahmet-ugurlu', 'Ahmet Uğurlu', 'actor', 'Yadigar', 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'wikidata-q90197999', 'Zeynep Günay Tan', 'director', NULL, 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'publisher-sebnem-aksoy-acikalin', 'Şebnem Aksoy Açıkalın', 'writer', NULL, 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'wikidata-q107368556', 'Ali Demirel', 'writer', NULL, 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'pilot-raci-sasmaz', 'Raci Şaşmaz', 'writer', NULL, 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'pilot-bahadir-ozdener', 'Bahadır Özdener', 'writer', NULL, 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('esref-saati', 'publisher-cuneyt-aysan', 'Cüneyt Aysan', 'writer', NULL, 'https://www.sinematurk.com/film/24713-esref-saati-1-sezon'),
  ('genis-zamanlar', 'tvmaze-137606', 'Zuhal Olcay', 'actor', 'Ayla Dinçer', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-152903', 'Özge Özberk', 'actor', 'Zehra Mercan', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-113563', 'Oktay Kaynarca', 'actor', 'Tarık Sayar', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-152918', 'Hakan Eratik', 'actor', NULL, 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-141147', 'Hakkı Ergök', 'actor', 'Erol Dinçer', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-201868', 'Ecem Uzun', 'actor', 'Bilge Dinçer', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-444619', 'Füsun Demirel', 'actor', 'Fatik Mercan', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'publisher-koray-ergun', 'Koray Ergun', 'actor', 'Hasan', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-137993', 'Fatih Koyunoğlu', 'actor', 'Recep', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'publisher-semra-dincer', 'Semra Dinçer', 'actor', 'Sıdıka', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-137283', 'Başak Sayan', 'actor', 'Suna', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'publisher-neslihan-kolayli', 'Neslihan Kolaylı', 'actor', 'Neşe', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'tvmaze-141152', 'Aliye Uzunatağan', 'actor', 'Şule', 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'pilot-serdar-akar', 'Serdar Akar', 'director', NULL, 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('genis-zamanlar', 'wikidata-q6087255', 'Mahinur Ergun', 'writer', NULL, 'https://setem.org.tr/uyeler/mahinur-ergun/'),
  ('guldunya', 'tvmaze-187640', 'Sanem Çelik', 'actor', 'Gizem', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-erhan-emre', 'Erhan Emre', 'actor', 'Murat', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-onur-bayraktar', 'Onur Bayraktar', 'actor', 'Süleyman', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-nihal-yalcin', 'Nihal Yalçın', 'actor', NULL, 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'tvmaze-204995', 'Ayça Damgacı', 'actor', 'Aynur', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-ruchan-caliskur', 'Rüçhan Çalışkur', 'actor', 'Kadife', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'tvmaze-199189', 'Zuhal Gencer', 'actor', 'Hamiyet', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-turku-hazer', 'Türkü Hazer', 'actor', 'Bahar', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'tvmaze-136757', 'Ebru Özkan', 'actor', 'Duru', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'tvmaze-148324', 'Rıza Kocaoğlu', 'actor', 'Azat', 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'wikidata-q6035157', 'Ömür Atay', 'director', NULL, 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-yildiz-tunc', 'Yıldız Tunç', 'writer', NULL, 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-murat-lutfu', 'Murat Lütfü', 'writer', NULL, 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-ethem-yekta', 'Ethem Yekta', 'writer', NULL, 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707'),
  ('guldunya', 'publisher-mehmet-bilal', 'Mehmet Bilal', 'writer', NULL, 'https://bianet.org/yazi/kullerinden-yeniden-yesermeye-baslayan-guldunya-ya-mektup-112707')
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
