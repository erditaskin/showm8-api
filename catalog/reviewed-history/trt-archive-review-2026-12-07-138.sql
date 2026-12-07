-- Original TRT broadcast count follows the November 1988 finale listing.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('serceler-goc-etmez', 'Serçeler Göç Etmez', 1988, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-11-14/58', ARRAY[3], 'TRT 1');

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
  ('serceler-goc-etmez', 'publisher-meral-orhonsay', 'Meral Orhonsay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-savas-yurttas', 'Savaş Yurttaş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-bahar-oztan', 'Bahar Öztan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-pembe-mutlu', 'Pembe Mutlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-arzu-aydin', 'Arzu Aydın', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-aliye-rona', 'Aliye Rona', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-bahri-selin', 'Bahri Selin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-erol-durak', 'Erol Durak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-zeynel-karaca', 'Zeynel Karaca', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'tvmaze-413846', 'Bülent Polat', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-osman-yagmurdereli', 'Osman Yağmurdereli', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-gul-erda', 'Gül Erda', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-figen-basaran', 'Figen Başaran', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-eda-akyuz', 'Eda Akyüz', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-unal-kupeli', 'Ünal Küpeli', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/11/4/4'),
  ('serceler-goc-etmez', 'publisher-hasmet-zeybek', 'Haşmet Zeybek', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-05-23/12')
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
