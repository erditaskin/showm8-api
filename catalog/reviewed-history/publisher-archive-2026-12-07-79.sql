-- Show TV listings corroborate the broadcast: https://egazete.cumhuriyet.com.tr/en/catalog/192/1998/11/5/16
-- The season split comes from retrospective records. Cast and crew come from SinemaTürk.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('orumcek', 'Örümcek', 1997, 'Drama', 'drama', 'https://www.sinematurk.com/film/7536-oeruemcek', 'https://www.turkcewiki.tr-tr.nina.az/%C3%96r%C3%BCmcek_(dizi).html', ARRAY[39,15,17,39], 'Show TV');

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
  ('orumcek', 'publisher-nilufer-kurt', 'Nilüfer Kurt', 'actor', 'Neslişah Danişment', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-154210', 'İpek Tenolcay', 'actor', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-aykut-sozeri', 'Aykut Sözeri', 'actor', 'Ayhan Gün', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-182060', 'Betül Arım', 'actor', 'Candan', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-semra-dincer', 'Semra Dinçer', 'actor', 'Merve', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-sezai-aydin', 'Sezai Aydın', 'actor', 'Yılmaz', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-173972', 'Serhan Yavaş', 'actor', 'Şekip Komiser', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-138251', 'Erkan Sever', 'actor', 'Cihan', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-nursah-okay', 'Nurşah Okay', 'actor', 'Serpil', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-murat-oncul', 'Murat Öncül', 'actor', 'Birol', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-463428', 'Mihriban Er', 'actor', 'Fatma', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-dogan-aybay', 'Doğan Aybay', 'actor', 'Rahmi', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-betul-kizilok-bavli', 'Betül Kızılok Bavli', 'actor', 'Keriman', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-ali-yayli', 'Ali Yaylı', 'actor', 'Satılmış', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-batuhan-goksu', 'Batuhan Göksu', 'actor', 'Alican', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-154489', 'Merve Erdoğan', 'actor', 'Tuğçe', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-selcun-sonat', 'Selçun Sonat', 'actor', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-tayfun-sengoz', 'Tayfun Şengöz', 'actor', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-funda-gurdag', 'Funda Gürdağ', 'actor', 'Sevda', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-ozden-ozgurdal', 'Özden Özgürdal', 'actor', 'Polat', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-mehmet-tepe', 'Mehmet Tepe', 'actor', 'Serdar', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-erten-ucgozen', 'Erten Üçgözen', 'actor', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-499401', 'Engin Yüksel', 'actor', 'Asım Komiser', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-mursel-yaylali', 'Mürsel Yaylalı', 'actor', 'Cevdet', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-inci-ultay', 'İnci Ültay', 'actor', 'Gülizar', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-ahmet-tasdemir', 'Ahmet Taşdemir', 'actor', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-tugce-sezgin', 'Tuğçe Sezgin', 'actor', 'Dilara', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-aydan-kalinaga', 'Aydan Kalınağa', 'actor', 'Keriman', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-kazim-aksar', 'Kazım Akşar', 'actor', 'Cemil Doğu', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-137260', 'Asuman Dabak', 'actor', 'Emine', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-188224', 'Özgür Ozan', 'actor', 'Piyano Öğretmeni', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-tolga-ustuner', 'Tolga Üstüner', 'actor', 'Nejat', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-sinem-uretmen', 'Sinem Üretmen', 'actor', 'Füsun', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-206074', 'Şinasi Yurtsever', 'actor', 'Cin Ali', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-166068', 'Aysun Metiner', 'actor', 'Sabahat', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-zeynep-gokce', 'Zeynep Gökçe', 'actor', 'Şenay', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-iskender-bagcilar', 'İskender Bağcılar', 'actor', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-serkan-donmez', 'Serkan Dönmez', 'actor', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'tvmaze-137359', 'Murat Aygen', 'actor', 'Kemal', 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-zeynep-tor', 'Zeynep Tor', 'director', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'writer', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek'),
  ('orumcek', 'publisher-semra-dincer', 'Semra Dinçer', 'writer', NULL, 'https://www.sinematurk.com/film/7536-oeruemcek')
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
