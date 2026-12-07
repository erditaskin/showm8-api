-- Two verified 2006 series from the atv and Star TV schedules.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hayatim-sana-feda', 'Hayatım Sana Feda', 2006, 'Drama', 'drama', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda', 'https://thetvdb.com/series/137381-show', ARRAY[8], 'atv'),
  ('sirca-kosk', 'Sırça Köşk', 2006, 'Drama', 'drama', 'https://www.sinemalar.com/film/8535/sirca-kosk', 'https://www.tiyatrodunyasi.com/oyuncu_detay.asp?oyuncuid=649', ARRAY[4], 'Star TV');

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
  ('sirca-kosk', 'wikidata-q6090129', 'Onur Ünlü', 'writer', NULL, 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('hayatim-sana-feda', 'tvmaze-209332', 'Tamer Karadağlı', 'actor', 'Levent Başaran', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'tvmaze-137289', 'Deniz Uğur', 'actor', 'Zeynep Başaran', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-asu-emre', 'Asu Emre', 'actor', 'İrina', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-gorkem-arda-keskin', 'Görkem Arda Keskin', 'actor', 'Alper Başaran', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-sahap-sayilgan', 'Şahap Sayılgan', 'actor', 'Egemen Gündüz', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'tvmaze-181334', 'Belma Canciğer', 'actor', 'Filiz Gündüz', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'tvmaze-209125', 'Zuhal Yalçın', 'actor', 'Elmas', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-nedim-saban', 'Nedim Saban', 'actor', 'Semih', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-kutay-kokturk', 'Kutay Köktürk', 'actor', 'Necdet', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-huseyin-koroglu', 'Hüseyin Köroğlu', 'actor', 'Hakan', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'tvmaze-134644', 'İştar Gökseven', 'actor', 'Okay', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-isik-aras', 'Işık Aras', 'actor', 'Güzide', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-ulvi-alacakaptan', 'Ulvi Alacakaptan', 'actor', 'Salih Zeki', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-demet-soz', 'Demet Söz', 'actor', 'Derya', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'tvmaze-172966', 'Murat Serezli', 'actor', 'Ayhan', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-erdal-ugurlu', 'Erdal Uğurlu', 'actor', 'Kenan', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-nilay-senturk', 'Nilay Şentürk', 'actor', NULL, 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-aliye-mutlu', 'Aliye Mutlu', 'actor', NULL, 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-yasar-aydinlioglu', 'Yaşar Aydınlıoğlu', 'actor', 'Fikret', 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-muge-uyar', 'Müge Uyar', 'actor', NULL, 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-tarkan-karlidag', 'Tarkan Karlıdağ', 'director', NULL, 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-gani-mujde', 'Gani Müjde', 'writer', NULL, 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('hayatim-sana-feda', 'publisher-emre-bulbul', 'Emre Bülbül', 'writer', NULL, 'https://www.sinematurk.com/film/18418-hayatim-sana-feda'),
  ('sirca-kosk', 'tvmaze-138789', 'Ece Uslu', 'actor', 'Cahide Kutlu', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'tvmaze-98606', 'Levent Can', 'actor', 'Serdar Kutlu', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-asli-pinar', 'Aslı Pınar', 'actor', 'Deniz Kutlu', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-gorkem-arda-keskin', 'Görkem Arda Keskin', 'actor', 'Kerem Kutlu', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'tvmaze-152918', 'Hakan Eratik', 'actor', 'Aziz Derman', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'tvmaze-136514', 'Ali İpin', 'actor', 'Üstün Sözeri', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-seda-orsel', 'Seda Orsel', 'actor', 'Hülya Sözeri', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-celik-bilge', 'Çelik Bilge', 'actor', 'Bedri Derman', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-baris-kucukguler', 'Barış Küçükgüler', 'actor', 'Ömer Derman', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-gamze-gozalan', 'Gamze Gözalan', 'actor', 'Fahriye', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'tvmaze-462148', 'Ali Savaşçı', 'actor', 'Mercan Kara', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-koray-ezgin', 'Koray Ezgin', 'actor', 'Ozan Maral', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-adalet-cimen', 'Adalet Çimen', 'actor', 'Gözde Barım', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'tvmaze-138231', 'Suzan Aksoy', 'actor', 'Güler Sözeri', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'tvmaze-194084', 'Numan Çakır', 'actor', 'Numan', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-ahmet-ilker-okumus', 'Ahmet İlker Okumuş', 'actor', 'Amcaoğlu', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-adem-durmus', 'Adem Durmuş', 'actor', 'Adem', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-hakan-bozyigit', 'Hakan Bozyiğit', 'actor', 'Arif', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-oner-ates', 'Öner Ateş', 'actor', 'Recep', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-hazel-camlidere', 'Hazel Çamlıdere', 'actor', NULL, 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-furkan-ozbalkan', 'Furkan Özbalkan', 'actor', 'Rıza', 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-gulcin-gulbahce', 'Gülçin Gülbahçe', 'director', NULL, 'https://www.sinemalar.com/film/8535/sirca-kosk'),
  ('sirca-kosk', 'publisher-funda-alp', 'Funda Alp', 'writer', NULL, 'https://www.sinemalar.com/film/8535/sirca-kosk')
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
