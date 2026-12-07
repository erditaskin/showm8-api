-- Numbered premieres and Sakinler Apartmanı cast confirmed by contemporary listings.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

INSERT INTO seasons (show_slug, number)
SELECT slug, 1 FROM shows WHERE slug = 'hanife-hala'
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, 1, 1, 'Dursun’un Rüyası' FROM shows WHERE slug = 'hanife-hala'
ON CONFLICT DO NOTHING;

UPDATE episodes SET title = 'Mahmut Sakin İş Başında'
WHERE show_slug = 'sakinler-apartmani' AND season = 1 AND number = 1 AND title = '1. Bölüm';

WITH evidence(slug, url) AS (
  VALUES
    ('hanife-hala', 'https://www.gastearsivi.com/gazete/milliyet2/1974-09-17/8'),
    ('sakinler-apartmani', 'https://www.gastearsivi.com/gazete/milliyet2/1977-06-25/12')
)
UPDATE shows s
SET metadata = jsonb_set(s.metadata, '{premiereSourceUrl}', to_jsonb(evidence.url))
FROM evidence
WHERE s.slug = evidence.slug AND s.metadata->>'premiereSourceUrl' IS NULL;

WITH additions(id, name, kind, character, source) AS (
  VALUES
    ('publisher-fusun-demirer', 'Füsun Demirer', 'actor', 'Cevriye', 'https://www.gastearsivi.com/gazete/tvde7gun/1977-07-11/32'),
    ('publisher-osman-gidisoglu', 'Osman Gidişoğlu', 'actor', 'Hurşit Halim Selim', 'https://www.gastearsivi.com/gazete/tvde7gun/1977-06-06/14')
), missing AS (
  SELECT jsonb_agg(to_jsonb(additions)) AS entries
  FROM additions, app_reference r
  WHERE r.name = 'credits' AND r.value ? 'sakinler-apartmani'
    AND NOT EXISTS (
      SELECT 1 FROM jsonb_array_elements(r.value->'sakinler-apartmani') e
      WHERE catalog_canonical_person(e->>'id') = catalog_canonical_person(additions.id)
        AND e->>'kind' = additions.kind
    )
)
UPDATE app_reference r
SET value = jsonb_set(r.value, '{sakinler-apartmani}', (r.value->'sakinler-apartmani') || missing.entries, false)
FROM missing
WHERE r.name = 'credits' AND missing.entries IS NOT NULL;

COMMIT;
