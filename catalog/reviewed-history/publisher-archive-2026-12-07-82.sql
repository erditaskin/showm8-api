-- Erler Film finale uploads establish both episode totals.
-- Sevginin Gücü broadcast year and crew: https://egazete.cumhuriyet.com.tr/katalog/192/1994/2/22/25
-- Sibel cast and network: https://creditsrolled.com/shows/sibel
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('sevginin-gucu', 'Sevginin Gücü', 1994, 'Drama', 'drama', 'https://seenorio.com/tr/dizi/sevginin-gucu', 'https://www.youtube.com/watch?v=pHlzaDjj2oo', ARRAY[13], 'Show TV'),
  ('sibel', 'Sibel', 1998, 'Drama', 'drama', 'https://www.youtube.com/watch?v=LoaBifCReOw', 'https://www.youtube.com/watch?v=LoaBifCReOw', ARRAY[11], 'Kanal D');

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
  ('sevginin-gucu', 'tvmaze-123016', 'Hülya Avşar', 'actor', 'Sevgi', 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-tarik-tarcan', 'Tarık Tarcan', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-tolga-savaci', 'Tolga Savacı', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-fatma-belgen', 'Fatma Belgen', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'tvmaze-209334', 'Volkan Severcan', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-engin-koc', 'Engin Koç', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-efgan-efekan', 'Efgan Efekan', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-merih-akalin', 'Merih Akalın', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-gulay-onay', 'Gülay Onay', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-maide-ercelebi', 'Maide Erçelebi', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-aylin-guney', 'Aylin Güney', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-saltuk-kaplangi', 'Saltuk Kaplangı', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-turgut-ozatay', 'Turgut Özatay', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-suheyl-egriboz', 'Süheyl Eğriboz', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-faruk-savun', 'Faruk Savun', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-umit-akbulut', 'Ümit Akbulut', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-bulent-ufuk', 'Bülent Ufuk', 'actor', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-umit-efekan', 'Ümit Efekan', 'director', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sevginin-gucu', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://seenorio.com/tr/dizi/sevginin-gucu'),
  ('sibel', 'tvmaze-189196', 'Sibel Can', 'actor', 'Sibel', 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-hakan-ural', 'Hakan Ural', 'actor', 'Orhan', 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-demet-akalin', 'Demet Akalın', 'actor', 'Deniz', 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-tanju-korel', 'Tanju Korel', 'actor', 'Rıza', 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-murat-soydan', 'Murat Soydan', 'actor', 'Kamuran', 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-orcun-sonat', 'Orçun Sonat', 'actor', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'tvmaze-209334', 'Volkan Severcan', 'actor', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'tvmaze-349594', 'Cem Kurtoğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'tvmaze-142225', 'Cezmi Baskın', 'actor', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-karahan-cantay', 'Karahan Çantay', 'actor', 'Oktay', 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'tvmaze-182060', 'Betül Arım', 'actor', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-umut-sezgin', 'Umut Sezgin', 'actor', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-devrim-parscan', 'Devrim Parscan', 'actor', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'tvmaze-98150', 'Ayşegül Ünsal', 'actor', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-samim-deger', 'Samim Değer', 'director', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw'),
  ('sibel', 'publisher-serpil-akillioglu', 'Serpil Akıllıoğlu', 'writer', NULL, 'https://www.youtube.com/watch?v=LoaBifCReOw')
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
