-- tabii lists 26 episodes in season one; the original run contains 52 episodes.
-- https://www.youtube.com/watch?v=mqNKBd5OBtY
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('umut-taksi', 'Umut Taksi', 1992, 'Komedi', 'comedy', 'https://sinematurkiye.com/dizi/umut-taksi', 'https://www.tabii.com/tr/detail/741/umut-taksi', ARRAY[26,26], 'TRT 1');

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
       (number + COALESCE((SELECT SUM(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('umut-taksi', 'publisher-dilaver-uyanik', 'Dilaver Uyanık', 'actor', NULL, 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'tvmaze-409514', 'Yılmaz Erdoğan', 'actor', 'Halit', 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'tvmaze-209343', 'Ferdi Akarnur', 'actor', NULL, 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'publisher-necati-bilgic', 'Necati Bilgiç', 'actor', NULL, 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'publisher-tayfun-coragan', 'Tayfun Çorağan', 'actor', NULL, 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'publisher-nuvit-ozdogru', 'Nüvit Özdoğru', 'actor', NULL, 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'publisher-ayla-algan', 'Ayla Algan', 'actor', NULL, 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'publisher-meral-zeren', 'Meral Zeren', 'actor', 'Bahriye', 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'publisher-yusuf-kurcenli', 'Yusuf Kurçenli', 'director', NULL, 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'publisher-avni-kutukoglu', 'Avni Kütükoğlu', 'director', NULL, 'https://sinematurkiye.com/dizi/umut-taksi'),
  ('umut-taksi', 'tvmaze-409514', 'Yılmaz Erdoğan', 'writer', NULL, 'https://sinematurkiye.com/dizi/umut-taksi')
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
