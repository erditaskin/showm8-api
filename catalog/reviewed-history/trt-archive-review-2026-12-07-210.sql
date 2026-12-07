-- Published episode counts and a verified TRT series under its credited title.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM shows
    WHERE (title IN ('Hayatım Roman', 'Hayatın Romanı') AND year BETWEEN 1977 AND 1979)
       OR slug = 'hayatim-roman'
    EXCEPT
    SELECT 1 FROM shows WHERE slug = 'hayatim-roman' AND year = 1978
      AND metadata->>'sourceUrl' = 'https://setem.org.tr/uyeler/naci-celik-berksoy/'
      AND NOT EXISTS (
        SELECT 1 FROM shows duplicate
        WHERE duplicate.slug <> 'hayatim-roman'
          AND duplicate.title IN ('Hayatım Roman', 'Hayatın Romanı') AND duplicate.year BETWEEN 1977 AND 1979
      )
  ) THEN
    RAISE EXCEPTION 'Conflicting historical Hayatım Roman record';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
VALUES ('hayatim-roman', 'Hayatım Roman', 1978, 'Dram', '—',
  'https://s8-media.erdapi.com/catalog/placeholders/show.webp', '#292d3d', 1, 1,
  jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', 'TRT 1', 'genre', 'drama',
    'sourceUrl', 'https://setem.org.tr/uyeler/naci-celik-berksoy/',
    'episodeSourceUrl', 'https://www.neokuyorum.org/arsiv-odasi-tanpinarin-saatleri-ayarlama-enstitusu-tv-dizisi-oluyor/'))
ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number) VALUES ('hayatim-roman', 1)
ON CONFLICT DO NOTHING;

WITH coverage(slug, first_episode, last_episode) AS (
  VALUES ('hanife-hala', 2, 11), ('is-istir', 2, 7), ('hayatim-roman', 1, 5)
)
INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, 1, number, number || '. Bölüm'
FROM coverage
CROSS JOIN LATERAL generate_series(first_episode, last_episode) AS number
ON CONFLICT DO NOTHING;

WITH evidence(slug, source_key, url) AS (
  VALUES
    ('hanife-hala', 'episodeCountSourceUrl', 'https://www.gastearsivi.com/gazete/tvde7gun/1976-02-02/9'),
    ('is-istir', 'episodeCountSourceUrl', 'https://www.neokuyorum.org/arsiv-odasi-tanpinarin-saatleri-ayarlama-enstitusu-tv-dizisi-oluyor/'),
    ('sakinler-apartmani', 'episodeTwoSourceUrl', 'https://www.gastearsivi.com/gazete/milliyet2/1977-07-02/10')
)
UPDATE shows s
SET metadata = jsonb_set(s.metadata, ARRAY[evidence.source_key], to_jsonb(evidence.url))
FROM evidence
WHERE s.slug = evidence.slug AND s.metadata->>evidence.source_key IS NULL;

WITH reviewed(id, name, kind, source) AS (
  VALUES
    ('publisher-naci-celik-berksoy', 'Naci Çelik Berksoy', 'director', 'https://setem.org.tr/uyeler/naci-celik-berksoy/'),
    ('publisher-ahmet-soner', 'Ahmet Soner', 'writer', 'https://www.tersninja.com/bir-senarist-ve-turk-sinemasi-2-ahmet-soner-bolum-2/')
), by_series AS (
  SELECT jsonb_build_object('hayatim-roman', jsonb_agg(to_jsonb(reviewed))) AS value FROM reviewed
)
INSERT INTO app_reference (name, value)
SELECT 'credits', value FROM by_series
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value
WHERE NOT (app_reference.value ? 'hayatim-roman');

COMMIT;
