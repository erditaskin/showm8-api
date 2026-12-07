-- The combined TRT run includes four Diriklik episodes and four Uçakan episodes.
-- Episode titles: https://sineevren.com/film/8011-insanlar-yasadikca
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('insanlar-yasadikca', 'İnsanlar Yaşadıkça', 1989, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1989/12/8/4', 'https://esenler.bel.tr/wp-content/uploads/2021/07/Mesut-Ucakan-kitap_123.BolumCiftli.pdf#page=14', ARRAY[8], 'TRT 3');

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
SELECT 'insanlar-yasadikca', 1, reviewed.number, reviewed.title
FROM (VALUES
  (1, 'Gül Sokak'), (2, 'Arabacı Cafer'), (3, 'Hattat Nuri'), (4, 'Terzi Seyfi'),
  (5, 'Mağlupların Zaferi'), (6, 'Bana Gül Attılar'),
  (7, 'Alamancının Düğünü'), (8, 'Atma Recep')
) AS reviewed(number, title)
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('insanlar-yasadikca', 'publisher-erol-gunaydin', 'Erol Günaydın', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('insanlar-yasadikca', 'publisher-kadir-savun', 'Kadir Savun', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('insanlar-yasadikca', 'publisher-agah-hun', 'Agâh Hün', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('insanlar-yasadikca', 'publisher-hikmet-karagoz', 'Hikmet Karagöz', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('insanlar-yasadikca', 'publisher-ayse-kucukfiliz', 'Ayşe Küçükfiliz', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('insanlar-yasadikca', 'publisher-bahadir-tok', 'Bahadır Tok', 'actor', NULL, 'https://www.dunyabizim.com/yer-yarildi-da-icine-mi-girdi'),
  ('insanlar-yasadikca', 'publisher-salih-diriklik', 'Salih Diriklik', 'director', NULL, 'https://esenler.bel.tr/wp-content/uploads/2021/07/Mesut-Ucakan-kitap_123.BolumCiftli.pdf#page=14'),
  ('insanlar-yasadikca', 'publisher-mesut-ucakan', 'Mesut Uçakan', 'director', NULL, 'https://esenler.bel.tr/wp-content/uploads/2021/07/Mesut-Ucakan-kitap_123.BolumCiftli.pdf#page=14'),
  ('insanlar-yasadikca', 'publisher-mustafa-kutlu', 'Mustafa Kutlu', 'writer', NULL, 'https://sineevren.com/film/8011-insanlar-yasadikca'),
  ('insanlar-yasadikca', 'publisher-salih-diriklik', 'Salih Diriklik', 'writer', NULL, 'https://sineevren.com/film/8011-insanlar-yasadikca')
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

UPDATE app_reference AS reference
SET value = jsonb_set(value, '{cicekler-acmak-ister}', (
  SELECT jsonb_agg(
    CASE WHEN credit->>'id' = 'publisher-efkan-efekan' THEN credit || jsonb_build_object(
      'id', 'publisher-efgan-efekan', 'name', 'Efgan Efekan',
      'source', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-06-02/11'
    ) ELSE credit END ORDER BY position
  )
  FROM jsonb_array_elements(value->'cicekler-acmak-ister') WITH ORDINALITY AS entries(credit, position)
))
WHERE reference.name = 'credits'
  AND value->'cicekler-acmak-ister' @> '[{"id":"publisher-efkan-efekan"}]';

COMMIT;
