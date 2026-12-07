-- TRT tabii and TIMS confirm the totals. Yamak Ahmet original season split: https://sinemaz.com/dizi/yamak-ahmet/bolumler.
-- Mazi Kalbimde Yaradır season split: https://www.tvmaze.com/shows/81888/mazi-kalbimde-yaradir/episodes
-- TRT Nostalji credits Çağatay Tosun on the finale: https://www.youtube.com/watch?v=r27kMlvfaOs
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yamak-ahmet', 'Yamak Ahmet', 2011, 'Drama', 'drama', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon', 'https://www.tabii.com/tr/detail/7700/yamak-ahmet', ARRAY[20,40], 'TRT 1'),
  ('mazi-kalbimde-yaradir', 'Mazi Kalbimde Yaradır', 2011, 'Drama', 'drama', 'https://tims.tv/diziler/mazi-kalbimde-yaradir', 'https://www.tabii.com/tr/detail/8625/mazi-kalbimde-yaradir', ARRAY[18,8], 'TRT 1');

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
  ('yamak-ahmet', 'tvmaze-101027', 'Kemal Uçar', 'actor', 'Ahmet', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-134333', 'Başak Parlak', 'actor', 'Dilruba', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-191084', 'Ferit Aktuğ', 'actor', 'Ferhat', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-emrah-elciboga', 'Emrah Elçiboğa', 'actor', 'Sermet', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-154210', 'İpek Tenolcay', 'actor', 'Şemsinur Kalfa', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-yusuf-atala', 'Yusuf Atala', 'actor', 'İhsan Usta', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-yavuz-topoyan', 'Yavuz Topoyan', 'actor', 'Şekerci Recep', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-157648', 'Burak Tamdoğan', 'actor', 'Emin Usta', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-alay-cihan', 'Alay Cihan', 'actor', 'Yunus Usta', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-yunus-emre-kilinc', 'Yunus Emre Kılınç', 'actor', 'Nurullah', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-171085', 'Atilla Pekdemir', 'actor', 'İhsan Usta', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-burhan-yildiz', 'Burhan Yıldız', 'actor', 'Kerem', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-metin-yildirim', 'Metin Yıldırım', 'actor', 'Şehriyar Usta', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-umit-yesin', 'Ümit Yesin', 'actor', 'Dursun Ali', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-ipek-duzgunkaya', 'İpek Düzgünkaya', 'actor', 'Didar', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-bahar-ozdogan', 'Bahar Özdoğan', 'actor', 'Gülşah', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-205652', 'Levent Sülün', 'actor', 'Hülasa', 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-185340', 'Mutlu Güney', 'actor', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-137901', 'Birsen Dürülü', 'actor', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-310170', 'Betül Şahin', 'actor', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'tvmaze-193590', 'Emin Gürsoy', 'actor', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-tarik-serbetcioglu', 'Tarık Şerbetçioğlu', 'actor', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-mustafa-turan', 'Mustafa Turan', 'actor', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-ugur-arslanoglu', 'Uğur Arslanoğlu', 'actor', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-gaye-turgut', 'Gaye Turgut', 'actor', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-hakan-arslan', 'Hakan Arslan', 'director', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-tugba-german', 'Tuğba German', 'director', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-semra-dundar', 'Semra Dündar', 'director', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'wikidata-q116586864', 'Günay Günaydın', 'director', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('yamak-ahmet', 'publisher-serap-ozgur', 'Serap Özgür', 'writer', NULL, 'https://www.sinematurk.com/film/45944-yamak-ahmet-2-sezon'),
  ('mazi-kalbimde-yaradir', 'tvmaze-101023', 'Sedef Avcı', 'actor', 'Müjgan', 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'tvmaze-137625', 'Özgür Çevik', 'actor', 'Ferit', 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'tvmaze-134491', 'Berk Hakman', 'actor', 'Selim', 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'tvmaze-209299', 'Boncuk Yılmaz', 'actor', 'Nalan', 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'tvmaze-137634', 'Selçuk Yöntem', 'actor', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'tvmaze-149881', 'Gülenay Kalkan', 'actor', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'publisher-melike-emiroglu', 'Melike Emiroğlu', 'actor', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'publisher-kaan-yilmaz', 'Kaan Yılmaz', 'actor', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'tvmaze-331016', 'Çağrı Şensoy', 'actor', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'publisher-gulru-pekdemir', 'Gülru Pekdemir', 'actor', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'tvmaze-403449', 'Kaan Turgut', 'actor', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'publisher-taner-elhan', 'Taner Elhan', 'director', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'publisher-kerem-cakiroglu', 'Kerem Çakıroğlu', 'director', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'wikidata-q6030160', 'Çağatay Tosun', 'director', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'publisher-sevgi-yilmaz', 'Sevgi Yılmaz', 'writer', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir'),
  ('mazi-kalbimde-yaradir', 'publisher-redife-zerener', 'Redife Zerener', 'writer', NULL, 'https://tims.tv/diziler/mazi-kalbimde-yaradir')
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
