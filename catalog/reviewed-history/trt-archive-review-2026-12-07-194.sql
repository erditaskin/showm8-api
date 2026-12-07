-- The 31 March 1979 schedule confirms the eighth episode was the finale.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('zeytinler-altinda', 'Zeytinler Altında', 1979, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7', 'https://egazete.cumhuriyet.com.tr/katalog/192/1979/3/31/9', ARRAY[8], 'TRT 1');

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
SELECT 'zeytinler-altinda', 1, reviewed.number, reviewed.title
FROM (VALUES
  (1, 'Ümit Öğretmen'), (2, 'Birlikten Kuvvet Doğar'), (3, 'Kaza'), (4, 'Remzi'),
  (5, 'Kaymakam'), (6, 'Seçim'), (7, 'İşler İşler'), (8, 'Senetler')
) AS reviewed(number, title)
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('zeytinler-altinda', 'publisher-ekmel-hurol', 'Ekmel Hürol', 'actor', 'Kerim Kırbıyıkoğlu', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'publisher-meral-gulercan', 'Meral Gülercan', 'actor', 'Ümit Öğretmen', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'tvmaze-193588', 'Yıldız Kültür', 'actor', 'Munise', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'publisher-sedat-demir', 'Sedat Demir', 'actor', 'Rıfat Altındiş', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'publisher-ilter-saatci', 'İlter Saatçı', 'actor', 'Aliye Ana', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'publisher-turker-tekin', 'Türker Tekin', 'actor', 'Cafer', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'publisher-beyazit-gulercan', 'Beyazıt Gülercan', 'actor', 'Remzi', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'publisher-erhan-gokgucu', 'Erhan Gökgücü', 'actor', 'Muhtar', 'https://egazete.cumhuriyet.com.tr/katalog/192/1979/3/31/9'),
  ('zeytinler-altinda', 'publisher-lutfu-ilkici', 'Lütfü İlkici', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1979/3/31/9'),
  ('zeytinler-altinda', 'publisher-mehmet-cerecioglu', 'Mehmet Cerecioğlu', 'actor', 'Kaymakam', 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'tvmaze-310376', 'Sönmez Atasoy', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1979/3/31/9'),
  ('zeytinler-altinda', 'publisher-tumay-dane', 'Tümay Dane', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7'),
  ('zeytinler-altinda', 'publisher-vasfi-uckan', 'Vasfi Uçkan', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1979-02-05/7')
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
