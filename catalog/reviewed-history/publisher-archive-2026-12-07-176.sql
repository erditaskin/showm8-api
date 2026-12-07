-- Early private-channel series. Portatif Hüseyin covers the documented 26-episode Star 1 order.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('belkis-hanimin-konagi', 'Belkıs Hanım’ın Konağı', 1992, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/7/12/10', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/8/21/17', ARRAY[26], 'Teleon'),
  ('portatif-huseyin', 'Portatif Hüseyin', 1991, 'Komedi', 'comedy', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9', ARRAY[26], 'Star TV');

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
  ('belkis-hanimin-konagi', 'publisher-nedret-guvenc', 'Nedret Güvenç', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/8/21/17'),
  ('belkis-hanimin-konagi', 'tvmaze-444619', 'Füsun Demirel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/8/21/17'),
  ('belkis-hanimin-konagi', 'publisher-aydemir-akbas', 'Aydemir Akbaş', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/8/21/17'),
  ('belkis-hanimin-konagi', 'publisher-aydin-tezel', 'Aydın Tezel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/8/21/17'),
  ('belkis-hanimin-konagi', 'publisher-erdogan-tokatli', 'Erdoğan Tokatlı', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/8/21/17'),
  ('belkis-hanimin-konagi', 'publisher-erdogan-tokatli', 'Erdoğan Tokatlı', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/8/21/17'),
  ('belkis-hanimin-konagi', 'publisher-hayati-corbacioglu', 'Hayati Çorbacıoğlu', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/8/21/17'),
  ('portatif-huseyin', 'publisher-nezih-tuncay', 'Nezih Tuncay', 'actor', 'Hüseyin', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-orcun-sonat', 'Orçun Sonat', 'actor', 'Ocakçı Osman', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-yasemin-kosal', 'Yasemin Koşal', 'actor', 'Sevda', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-ali-yalaz', 'Ali Yalaz', 'actor', 'Naci Bey', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-hadi-caman', 'Hadi Çaman', 'actor', 'Vasfi Bey', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-gonul-tuncay', 'Gönül Tuncay', 'actor', 'Nazmiye Hanım', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-kenan-pars', 'Kenan Pars', 'actor', 'Meyhaneci Baha', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-aysegul-uygurer', 'Ayşegül Uygurer', 'actor', 'Sekreter Gül', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-halit-akcatepe', 'Halit Akçatepe', 'actor', 'Çiçekçi Mahmut', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-ali-erdogan', 'Ali Erdoğan', 'actor', 'Yarası Tahir', 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-gul-erbil', 'Gül Erbil', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-murat-kuruz', 'Murat Kürüz', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9'),
  ('portatif-huseyin', 'publisher-nezih-tuncay', 'Nezih Tuncay', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1991-09-15/9')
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
