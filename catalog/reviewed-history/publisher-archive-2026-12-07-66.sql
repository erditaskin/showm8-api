-- Archive review of TRT and Kanal 6 dramas. Tele-Flaş uses 13 episodes according to the writer foundation and director interview, while early production coverage announced 26.
-- https://lapsusdergi.com/2020/05/07/biket-ilhan/
-- https://egazete.cumhuriyet.com.tr/en/catalog/192/1992/8/29/15
-- https://www.gastearsivi.com/gazete/tvde7gun/1989-06-05/13
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('oyle-bir-sey-ki', 'Öyle Bir Şey Ki', 1989, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48', 'https://www.kameraarkasi.org/yonetmenler/tulayeratalay.html', ARRAY[3], 'TRT 1'),
  ('tele-flas', 'Tele-Flaş', 1993, 'Suç', 'crime', 'https://egazete.cumhuriyet.com.tr/katalog/192/1993/1/6/10', 'https://tilahan.org/senaryolari/', ARRAY[13], 'Kanal 6');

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
  ('oyle-bir-sey-ki', 'publisher-efgan-efekan', 'Efgan Efekan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48'),
  ('oyle-bir-sey-ki', 'publisher-merve-ildeniz', 'Merve İldeniz', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48'),
  ('oyle-bir-sey-ki', 'tvmaze-162160', 'Kadriye Kenter', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48'),
  ('oyle-bir-sey-ki', 'publisher-kanat-tibet', 'Kanat Tibet', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48'),
  ('oyle-bir-sey-ki', 'publisher-seyma-ildeniz', 'Şeyma İldeniz', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48'),
  ('oyle-bir-sey-ki', 'publisher-biran-serdaroglu', 'Biran Serdaroğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48'),
  ('oyle-bir-sey-ki', 'publisher-tulay-eratalay', 'Tülay Eratalay', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48'),
  ('oyle-bir-sey-ki', 'publisher-tulay-eratalay', 'Tülay Eratalay', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-06-12/48'),
  ('tele-flas', 'publisher-sibel-turnagol', 'Sibel Turnagöl', 'actor', 'Ayşegül Burçak', 'https://egazete.cumhuriyet.com.tr/katalog/192/1993/1/6/10'),
  ('tele-flas', 'publisher-metin-belgin', 'Metin Belgin', 'actor', 'Başkomiser Celal', 'https://egazete.cumhuriyet.com.tr/katalog/192/1993/1/6/10'),
  ('tele-flas', 'publisher-biket-ilhan', 'Biket İlhan', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1993/1/6/10'),
  ('tele-flas', 'publisher-huseyin-karakas', 'Hüseyin Karakaş', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1993/1/6/10'),
  ('tele-flas', 'publisher-attila-ilhan', 'Attila İlhan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1993/1/6/10')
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
