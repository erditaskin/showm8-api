-- The cast and final run are drawn from April–June 1981 coverage. Milliyet lists episode 3 on May 28 and the finale on June 13.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('laf-aramizda-1981', 'Laf Aramızda', 1981, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4', 'https://www.gastearsivi.com/gazete/milliyet2/1981-06-13/10', ARRAY[4], 'TRT 1');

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
  ('laf-aramizda-1981', 'tvmaze-411013', 'Mehmet Ali Erbil', 'actor', 'Mehmet Ali', 'https://www.gastearsivi.com/gazete/milliyet2/1981-06-13/10'),
  ('laf-aramizda-1981', 'tvmaze-137266', 'Ayşen Gruda', 'actor', 'Müjgan', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-ertug-koruyan', 'Ertuğ Koruyan', 'actor', 'Necdet', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-suzan-avci', 'Suzan Avcı', 'actor', 'Perizat Hanım', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-ajlan-aktug', 'Ajlan Aktuğ', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-kenan-buke', 'Kenan Büke', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-filiz-ersurer', 'Filiz Ersürer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-zafer-onen', 'Zafer Önen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-yasar-guner', 'Yaşar Güner', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-reha-yurdakul', 'Reha Yurdakul', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-erol-evgin', 'Erol Evgin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-izzet-altinmese', 'İzzet Altınmeşe', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1981-05-28/10'),
  ('laf-aramizda-1981', 'publisher-yasar-ozel', 'Yaşar Özel', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1981-06-13/10'),
  ('laf-aramizda-1981', 'publisher-gonul-yazar', 'Gönül Yazar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/milliyet2/1981-06-13/10'),
  ('laf-aramizda-1981', 'publisher-aydogan-ergezen', 'Aydoğan Ergezen', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-cenan-saltik', 'Cenan Saltık', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4'),
  ('laf-aramizda-1981', 'publisher-suavi-sualp', 'Suavi Süalp', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1981/4/22/4')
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
