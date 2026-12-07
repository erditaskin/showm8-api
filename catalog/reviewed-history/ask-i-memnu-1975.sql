\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM shows
    WHERE (slug = 'ask-i-memnu-1975' AND year <> 1975)
       OR (title = 'Aşk-ı Memnu' AND year = 1975 AND slug <> 'ask-i-memnu-1975')
  ) THEN
    RAISE EXCEPTION 'Conflicting identity for the 1975 TRT adaptation';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
VALUES (
  'ask-i-memnu-1975', 'Aşk-ı Memnu', 1975, 'Drama', '—',
  'https://s8-media.erdapi.com/catalog/placeholders/show.webp', '#292d3d', 1, 1,
  jsonb_build_object('country', 'tr', 'language', 'tr', 'status', 'ended', 'genre', 'drama',
    'sourceUrl', 'https://www.youtube.com/watch?v=wnj85TcB1sQ',
    'episodeSourceUrl', 'https://thetvdb.com/series/ask-i-memnu/allseasons/official')
) ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number) VALUES ('ask-i-memnu-1975', 1)
ON CONFLICT DO NOTHING;
INSERT INTO episodes (show_slug, season, number, title)
SELECT 'ask-i-memnu-1975', 1, number, number || '. Bölüm'
FROM generate_series(1, 6) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(id, name, kind, character) AS (
  VALUES ('publisher-mujde-ar', 'Müjde Ar', 'actor', 'Bihter'),
         ('publisher-salih-guney', 'Salih Güney', 'actor', 'Behlül'),
         ('publisher-neriman-koksal', 'Neriman Köksal', 'actor', 'Firdevs Hanım'),
         ('publisher-sukran-gungor', 'Şükran Güngör', 'actor', 'Adnan Bey'),
         ('tvmaze-137612', 'Itır Esen', 'actor', 'Nihal'),
         ('publisher-colpan-ilhan', 'Çolpan İlhan', 'actor', 'Matmazel de Courton'),
         ('publisher-halit-refig', 'Halit Refiğ', 'director', NULL),
         ('publisher-halit-refig', 'Halit Refiğ', 'writer', NULL)
)
INSERT INTO app_reference (name, value)
SELECT 'credits', jsonb_build_object('ask-i-memnu-1975', jsonb_agg(
  jsonb_strip_nulls(jsonb_build_object('id', id, 'name', name, 'kind', kind,
    'character', character, 'source', 'https://dergipark.org.tr/tr/download/article-file/4476794#page=5'))
)) FROM reviewed
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value;

COMMIT;
