-- TRT series verified against contemporary television listings and production credits.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('gunesli-yagmurlar', 'Güneşli Yağmurlar', 1990, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46', 'https://www.gastearsivi.com/gazete/tvde7gun/1990-01-01/56', ARRAY[13], 'TRT 1');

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
  ('gunesli-yagmurlar', 'publisher-haluk-kurtoglu', 'Haluk Kurtoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-nedret-guvenc', 'Nedret Güvenç', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-guzin-ozyagcilar', 'Güzin Özyağcılar', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-tayfun-coragan', 'Tayfun Çorağan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-guzin-coragan', 'Güzin Çorağan', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-rozet-hubes', 'Rozet Hubeş', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-sukru-turen', 'Şükrü Türen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-bestem-turen', 'Bestem Türen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-gul-konuralp', 'Gül Konuralp', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-turgut-arseven', 'Turgut Arseven', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-selin-sonmez', 'Selin Sönmez', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-ceyhun-erdem', 'Ceyhun Erdem', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-toron-karacaoglu', 'Toron Karacaoğlu', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-ismail-gungor', 'İsmail Güngör', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46'),
  ('gunesli-yagmurlar', 'publisher-fazil-hayati-corbacioglu', 'Fazıl Hayati Çorbacıoğlu', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1989-12-17/46')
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
