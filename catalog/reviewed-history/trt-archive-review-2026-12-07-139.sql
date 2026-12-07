-- Original TRT broadcast counts. The digital Kavanozdaki Adam release splits the final episode in two.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('kumar-1988', 'Kumar', 1988, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4', 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4', ARRAY[4], 'TRT 1'),
  ('kavanozdaki-adam', 'Kavanozdaki Adam', 1988, 'Bilim Kurgu', 'sci-fi', 'https://dergipark.org.tr/en/download/article-file/4537874#page=7', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-01-11/20', ARRAY[4], 'TRT 1');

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
  ('kumar-1988', 'publisher-murat-ilker', 'Murat İlker', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-burcu-burkut', 'Burcu Burkut', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-haluk-kurtoglu', 'Haluk Kurtoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-merih-akalin', 'Merih Akalın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-yavuzer-cetinkaya', 'Yavuzer Çetinkaya', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-salih-kirmizi', 'Salih Kırmızı', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'tvmaze-98161', 'Nergis Kumbasar', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-isik-aras', 'Işık Aras', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-bilal-inci', 'Bilal İnci', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-zafer-par', 'Zafer Par', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kumar-1988', 'publisher-zafer-par', 'Zafer Par', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/12/4/4'),
  ('kavanozdaki-adam', 'publisher-ahmet-mekin', 'Ahmet Mekin', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-metin-serezli', 'Metin Serezli', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'tvmaze-501899', 'Nevra Serezli', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-sevda-ferdag', 'Sevda Ferdağ', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-efgan-efekan', 'Efgan Efekan', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-erol-durak', 'Erol Durak', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-selma-sonat', 'Selma Sonat', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-ferdi-atuner', 'Ferdi Atuner', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-nil-unal', 'Nil Ünal', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-muge-tezman', 'Müge Tezman', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'tvmaze-413846', 'Bülent Polat', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-songul-beyce', 'Songül Beyçe', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-reha-yurdakul', 'Reha Yurdakul', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-tuncay-halicioglu', 'Tuncay Halıcıoğlu', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-seyfettin-karadayi', 'Seyfettin Karadayı', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-nezih-tunar', 'Nezih Tunar', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-mumtaz-alparslan', 'Mümtaz Alparslan', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-abdullah-ocal', 'Abdullah Öcal', 'actor', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-mesut-ucakan', 'Mesut Uçakan', 'director', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7'),
  ('kavanozdaki-adam', 'publisher-mesut-ucakan', 'Mesut Uçakan', 'writer', NULL, 'https://dergipark.org.tr/en/download/article-file/4537874#page=7')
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
