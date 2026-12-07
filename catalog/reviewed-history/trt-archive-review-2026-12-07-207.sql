-- Title and credit records for documented broadcasts with unverified original episode numbering.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('hanife-hala', 'Hanife Hala', 1974, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1974/10/15/6', 'https://www.gastearsivi.com/gazete/hey/1975-02-19/63', ARRAY[]::integer[], 'TRT 1'),
  ('mahmut-mangal', 'Mahmut Mangal', 1980, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tele_magazin/1980-05-19/3', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6', ARRAY[]::integer[], 'TRT 1'),
  ('mini-mini-buyukler', 'Mini Mini Büyükler', 1992, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1992-07-25/4', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/1/4/22', ARRAY[]::integer[], 'Kanal 6');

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
         'episodeCoverage', 'partial', 'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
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
  ('hanife-hala', 'publisher-beyhan-saran', 'Beyhan Saran', 'actor', 'Hanife Hala', 'https://dokumen.pub/beyhan-saran-sahnelere-bir-armaan.html'),
  ('hanife-hala', 'publisher-vasfi-uckan', 'Vasfi Uçkan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1974/10/15/6'),
  ('mahmut-mangal', 'publisher-yilmaz-koksal', 'Yılmaz Köksal', 'actor', 'Mahmut Mangal', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-erol-tas', 'Erol Taş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-sami-hazinses', 'Sami Hazinses', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-fusun-erbulak', 'Füsun Erbulak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-nubar-terziyan', 'Nubar Terziyan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-riza-pekkutsal', 'Rıza Pekkutsal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-yildirim-gencer', 'Yıldırım Gencer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-kayhan-yildizoglu', 'Kayhan Yıldızoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-hulusi-kentmen', 'Hulusi Kentmen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-turgut-borali', 'Turgut Boralı', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-nuran-aksoy', 'Nuran Aksoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-tevhit-bilge', 'Tevhit Bilge', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mahmut-mangal', 'publisher-renan-fosforoglu', 'Renan Fosforoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1980/5/10/6'),
  ('mini-mini-buyukler', 'publisher-necef-akra-ugurlu', 'Necef Akra Uğurlu', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1992-08-22/10')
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
