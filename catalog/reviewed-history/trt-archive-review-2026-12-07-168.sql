-- Dramatized historical miniseries, five episodes per the TRT archive inventory.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ittihat-ve-terakki-1982', 'Yakın Tarihimizde Bir Dernek: İttihat ve Terakki', 1982, 'Tarih', 'history', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211', 'https://www.gastearsivi.com/gazete/tele_magazin/1982-03-08/14', ARRAY[5], 'TRT 1');

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.year = p.year AND s.title IN (p.title, 'İttihat ve Terakki'))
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
  ('ittihat-ve-terakki-1982', 'publisher-erol-keskin', 'Erol Keskin', 'actor', 'Anlatıcı', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'tvmaze-217969', 'Engin Şenkan', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-kerim-afsar', 'Kerim Afşar', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-rustu-asyali', 'Rüştü Asyalı', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-aykut-sozeri', 'Aykut Sözeri', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-ali-hurol', 'Ali Hürol', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-kenan-isik', 'Kenan Işık', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-cezmi-gokalp', 'Cezmi Gökalp', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'tvmaze-136089', 'Zafer Ergin', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-erkan-yucel', 'Erkan Yücel', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-alp-oyken', 'Alp Öyken', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-mete-donmezer', 'Mete Dönmezer', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-lemi-bilgin', 'Lemi Bilgin', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-mehmet-atay', 'Mehmet Atay', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-burhan-terzioglu', 'Burhan Terzioğlu', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-kaya-akarsu', 'Kaya Akarsu', 'actor', 'Seslendirme', 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-ziya-oztan', 'Ziya Öztan', 'director', NULL, 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211'),
  ('ittihat-ve-terakki-1982', 'publisher-ziya-oztan', 'Ziya Öztan', 'writer', NULL, 'https://www.trt.net.tr/pdfs/books/gecmisten-gelecege-4.pdf#page=211')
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
