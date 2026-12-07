-- Three dramas from the atv autumn 2006 schedule.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ah-istanbul', 'Ah İstanbul', 2006, 'Drama', 'drama', 'https://www.imdb.com/title/tt0885542/', 'https://www.haber7.com/yasam/haber/210341-yesilcamin-starlari-reytinge-yenildi', ARRAY[11], 'atv'),
  ('erkekler-aglamaz', 'Erkekler Ağlamaz', 2006, 'Drama', 'drama', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458', 'https://www.castmedya.net/projeler/arsiv/erkekler-aglamaz/', ARRAY[11], 'atv'),
  ('gozyasi-cetesi', 'Gözyaşı Çetesi', 2006, 'Drama', 'drama', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi', 'https://sadibey.com/2006/08/18/gozyasi-cetesi/', ARRAY[9], 'atv');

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
  ('ah-istanbul', 'tvmaze-189196', 'Sibel Can', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'publisher-tarik-akan', 'Tarık Akan', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'tvmaze-137612', 'Itır Esen', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'tvmaze-138231', 'Suzan Aksoy', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'tvmaze-138225', 'Aslı Tandoğan', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'tvmaze-137360', 'Toprak Sağlam', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'tvmaze-348640', 'Serdar Yeğin', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'publisher-edip-sener', 'Edip Şener', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'tvmaze-137401', 'Goncagül Sunar', 'actor', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'publisher-serif-goren', 'Şerif Gören', 'director', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('ah-istanbul', 'wikidata-q6087255', 'Mahinur Ergun', 'writer', NULL, 'https://www.imdb.com/title/tt0885542/'),
  ('erkekler-aglamaz', 'tvmaze-127886', 'Serhat Tutumluer', 'actor', 'Murat', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'tvmaze-204982', 'Demet Evgar', 'actor', 'Zeynep', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-sebnem-sonmez', 'Şebnem Sönmez', 'actor', 'Ramize', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-engin-alkan', 'Engin Alkan', 'actor', 'Haydar Usta', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-hakan-buyuktopcu', 'Hakan Büyüktopçu', 'actor', 'Boncuk Emre', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'tvmaze-326260', 'Ayfer Dönmez', 'actor', 'Rabia', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-huseyin-erkanli', 'Hüseyin Erkanlı', 'actor', 'Joker Mustafa', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-ismet-ustekin', 'İsmet Üstekin', 'actor', 'Arif Bey', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'tvmaze-136304', 'Hakan Meriçliler', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'tvmaze-162687', 'Ferit Kaya', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-zeyno-ustunisik', 'Zeyno Üstünışık', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'tvmaze-181703', 'Fatih Dönmez', 'actor', 'Buğra', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-misak-toros', 'Misak Toros', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-emine-sans-umar', 'Emine Şans Umar', 'actor', 'Nalan', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'tvmaze-218158', 'Kadir Özdal', 'actor', 'Kürşat', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-mehmet-usta', 'Mehmet Usta', 'actor', 'İnce Memet', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-genco-caglar', 'Genco Çağlar', 'actor', 'Tahtabacak Zekai', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-serhat-nalbantoglu', 'Serhat Nalbantoğlu', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-aydin-sigali', 'Aydın Sigalı', 'actor', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-iraz-yontem', 'Iraz Yöntem', 'actor', 'İncigül', 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-sadullah-celen', 'Sadullah Celen', 'director', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-pinar-ordu', 'Pınar Ordu', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-nese-cehiz', 'Neşe Cehiz', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-ilker-baris', 'İlker Barış', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('erkekler-aglamaz', 'publisher-bilal-babaoglu', 'Bilal Babaoğlu', 'writer', NULL, 'https://www.senaristbir.org.tr/movie/erkekler-aglamaz-458'),
  ('gozyasi-cetesi', 'tvmaze-193445', 'Yetkin Dikinciler', 'actor', 'Cevahir', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-ayse-sule-bilgic', 'Ayşe Şule Bilgiç', 'actor', 'Berrin', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'tvmaze-139222', 'Yonca Cevher', 'actor', 'Güzin', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'tvmaze-138224', 'Teoman Kumbaracıbaşı', 'actor', 'Serdar', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'tvmaze-417759', 'Sibel Taşçıoğlu', 'actor', 'Seda', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-kayra-senocak', 'Kayra Şenocak', 'actor', 'Ali', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'tvmaze-136757', 'Ebru Özkan', 'actor', 'Deniz', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'tvmaze-193591', 'Nalan Yavuz', 'actor', 'Cavidan', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-ozlem-savas', 'Özlem Savaş', 'actor', 'Neval', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'tvmaze-136611', 'Didem Balçın', 'actor', 'Mine', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-sahika-koldemir', 'Şahika Koldemir', 'actor', NULL, 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-kemal-danaci', 'Kemal Danacı', 'actor', 'Kahya', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-ozan-gozel', 'Ozan Gözel', 'actor', NULL, 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-asli-kokce', 'Aslı Kökçe', 'actor', NULL, 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-burak-karaman', 'Burak Karaman', 'actor', NULL, 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-yurtsen-fidan', 'Yurtşen Fidan', 'actor', NULL, 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-alp-sunaoglu', 'Alp Sunaoğlu', 'actor', 'Yalçın', 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-haluk-bener', 'Haluk Bener', 'director', NULL, 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'wikidata-q31189612', 'Ersoy Güler', 'director', NULL, 'https://www.sinematurk.com/film/17436-goezyasi-cetesi'),
  ('gozyasi-cetesi', 'publisher-ali-ulvi-hunkar', 'Ali Ulvi Hünkar', 'writer', NULL, 'https://www.sinematurk.com/film/17436-goezyasi-cetesi')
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
