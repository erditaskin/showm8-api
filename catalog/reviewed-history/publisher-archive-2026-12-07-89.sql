-- The original 1993 run has 25 episodes in the producer archive.
-- The later SESAM entries are not mapped to the original run: https://sesam.org.tr/uyeler/erler-film/
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('cumbus-sokak', 'Cümbüş Sokak', 1993, 'Komedi', 'comedy', 'https://sineevren.com/film/8142-cuembues-sokak', 'https://www.turkerinanoglu.com/tr/diziler', ARRAY[25], 'Kanal 6');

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
  ('cumbus-sokak', 'publisher-semsi-inkaya', 'Şemsi İnkaya', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-asuman-arsan', 'Asuman Arsan', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'tvmaze-209334', 'Volkan Severcan', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-nilgun-belgun', 'Nilgün Belgün', 'actor', 'Zarife', 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-pelin-kormukcu', 'Pelin Körmükçü', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'tvmaze-464896', 'Buket Dereoğlu', 'actor', 'Helga', 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-nevzat-okcugil', 'Nevzat Okçugil', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-kayhan-yildizoglu', 'Kayhan Yıldızoğlu', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-volkan-saracoglu', 'Volkan Saraçoğlu', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'tvmaze-137912', 'Peker Açıkalın', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-hale-haykir', 'Hale Haykır', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-nedim-dogan', 'Nedim Doğan', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-zuhal-ustuntas', 'Zuhal Üstüntaş', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-sevda-kacak', 'Sevda Kaçak', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-hasan-yildiz', 'Hasan Yıldız', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-mustafa-ozkan', 'Mustafa Özkan', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-seda-sezer', 'Seda Sezer', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-kaya-gurel', 'Kaya Gürel', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-ali-saribas', 'Ali Sarıbaş', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-gungor-varli', 'Güngör Varlı', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-kerem-kokturk', 'Kerem Köktürk', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'tvmaze-182511', 'Tuna Arman', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-bahadir-tok', 'Bahadır Tok', 'actor', 'Ayıcı Mestan', 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-ayten-erman', 'Ayten Erman', 'actor', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-aram-gulyuz', 'Aram Gülyüz', 'director', NULL, 'https://sineevren.com/film/8142-cuembues-sokak'),
  ('cumbus-sokak', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://sineevren.com/film/8142-cuembues-sokak')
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
